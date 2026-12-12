"""One graph, one set of weights. Dispatch inside Core ML at the exact encoded length."""
from copy import deepcopy
from specialize import array_type, mil, operation
from variants import keep_softmax, padding, replace


def ops(spec):
    return spec.mlProgram.functions['main'].block_specializations['CoreML7']


def inputs(op):
    for group in op.inputs.values():
        yield from group.arguments


def scalar(name, n):
    op = operation('const', name)
    array_type(op.outputs[0], mil.INT32, [])
    v = op.attributes['val']
    v.type.CopyFrom(op.outputs[0].type)
    v.immediateValue.tensor.ints.values.append(n)
    return op


def conditional(spec, steps, branch_weights=False):
    short = deepcopy(spec)
    keep_softmax(short, steps)
    org = ops(spec)
    trimmed = ops(short)
    def key(op):
        y = op.outputs[0]
        return y.name
    # Hoist shared constants and frontend, preserving the original operation ordering.
    mapping = {key(op): op for op in trimmed.operations}
    common = {'mel', 'mel_length'}
    result = []
    for op in org.operations[:-1]:
        name = key(op)
        if name == 'input_17_cast_fp16':
            other = mapping['full_frontend']
            assert op.inputs == other.inputs
            result.append(other)
            common.add('full_frontend')
        elif branch_weights and op.type == 'constexpr_lut_to_dense' and 'module_pre_encode_conv_' not in name:
            # Keep the same blob references local to each branch so that the compiler
            # may prepack the constants, instead of expanding the palettes per request.
            continue
        elif op == mapping.get(name) and all(binding.name in common for binding in inputs(op)):
            result.append(deepcopy(op))
            common.update(y.name for y in op.outputs)
    assert 'encoder_length' in common and 'var_196_axes_0' in common
    length = operation('squeeze', 'actual_length')
    length.inputs['x'].arguments.add().name = 'encoder_length'
    length.inputs['axes'].arguments.add().name = 'var_196_axes_0'
    array_type(length.outputs[0], mil.INT32, [])
    result.extend([length, scalar('window_bound', steps)])
    predicate = operation('less_equal', 'fits')
    predicate.inputs['x'].arguments.add().name = 'actual_length'
    predicate.inputs['y'].arguments.add().name = 'window_bound'
    array_type(predicate.outputs[0], mil.BOOL, [])
    result.append(predicate)
    branch = operation('cond', 'obj_1_cast_fp16')
    array_type(branch.outputs[0], mil.FLOAT16, [1,1024,188])
    branch.inputs['pred'].arguments.add().name = 'fits'

    for label, source in [('fast_', trimmed), ('long_', org)]:
        aliases = {key: key for key in common}
        body = branch.blocks.add()
        if label == 'long_':
            aliases['input_17_cast_fp16'] = 'full_frontend'
        for original in source.operations[:-1]:
            name = key(original)
            if name in aliases:
                continue
            op = deepcopy(original)
            for value in op.outputs:
                aliases[value.name] = value.name = label + value.name
            op.attributes['name'].immediateValue.tensor.strings.values[0] = label + name
            for binding in inputs(op):
                binding.name = aliases[binding.name]
            body.operations.append(op)
        out = aliases['obj_1_cast_fp16']
        if label == 'fast_':
            body.operations.extend(padding('padded_output', out, [0,0,0,0,0,188-steps], [1,1024,188]))
            out = 'padded_output'
        body.outputs.append(out)
    result.extend([branch, deepcopy(org.operations[-1])])
    if not branch_weights:
        replace(org, result)
        return

    def weight_ids(seq):
        return [op.attributes['indices'].SerializeToString(deterministic=True)
                for op in seq if op.type == 'constexpr_lut_to_dense']

    for body in branch.blocks:
        assert sorted(weight_ids(org.operations)) == sorted(weight_ids(result) + weight_ids(body.operations))
    del org.operations[:]
    org.operations.extend(result)
