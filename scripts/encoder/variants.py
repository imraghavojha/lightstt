"""Two experiments to isolate shape-sensitive reductions. No parameter changes."""
from copy import deepcopy
from specialize import array_type, crop, dims, mil, operation, transform


def padding(name, source, amounts, final_shape, *, negative=False):
    spec = operation('const', name + '_pads')
    array_type(spec.outputs[0], mil.INT32, [len(amounts)])
    value = spec.attributes['val']
    value.type.CopyFrom(spec.outputs[0].type)
    value.immediateValue.tensor.ints.values.extend(amounts)
    yield spec
    op = operation('pad', name)
    array_type(op.outputs[0], mil.FLOAT16, final_shape)
    op.inputs['x'].arguments.add().name = source
    op.inputs['pad'].arguments.add().name = name + '_pads'
    for role, kind in [('mode', mil.STRING), ('constant_val', mil.FLOAT16)]:
        scalar = operation('const', name + '_' + role)
        array_type(scalar.outputs[0], kind, [])
        val = scalar.attributes['val']
        val.type.CopyFrom(scalar.outputs[0].type)
        if role == 'mode':
            val.immediateValue.tensor.strings.values.append('constant')
        else:
            import struct
            val.immediateValue.tensor.bytes.values = struct.pack('<e', -10000. if negative else 0.)
        yield scalar
        op.inputs[role].arguments.add().name = scalar.outputs[0].name
    yield op


def replace(block, operations):
    def weights(ops):
        return [op.SerializeToString(deterministic=True) for op in ops if op.type == 'constexpr_lut_to_dense']
    assert len(weights(operations)) == 294 and weights(block.operations) == weights(operations)
    del block.operations[:]
    block.operations.extend(operations)


def keep_softmax(spec, steps):
    # Preserve the original number of columns across the softmax reduction.
    transform(spec, steps)
    block = spec.mlProgram.functions['main'].block_specializations['CoreML7']
    result = []
    count = 0
    for original in block.operations:
        op = deepcopy(original)
        if op.type != 'softmax':
            result.append(op)
            continue
        count += 1
        old_name = op.outputs[0].name
        alias = 'scores_full_' + str(count)
        result.extend(padding(alias, op.inputs['x'].arguments[0].name,
                              [0, 0, 0, 0, 0, 0, 0, 188-steps], [1, 8, steps, 188], negative=True))
        op.inputs['x'].arguments[0].name = alias
        op.outputs[0].name = alias + '_out'
        op.outputs[0].type.tensorType.dimensions[-1].constant.size = 188
        result.append(op)
        result.extend(crop(old_name, alias + '_out', [0, 0, 0, 0], [1, 8, steps, steps]))
    assert count == 24
    replace(block, result)


def full_reduction(spec, steps):
    keep_softmax(spec, steps)
    block = spec.mlProgram.functions['main'].block_specializations['CoreML7']
    result = []
    count = 0
    for original in block.operations:
        op = deepcopy(original)
        if op.type == 'matmul' and dims(op.outputs[0]) == [1, 8, steps, 128]:
            count += 1
            for label, shape, pads in [
                ('x', [1,8,steps,188], [0,0,0,0,0,0,0,188-steps]),
                ('y', [1,8,188,128], [0,0,0,0,0,188-steps,0,0])]:
                binding = op.inputs[label].arguments[0]
                alias = label + '_reduction_' + str(count)
                result.extend(padding(alias, binding.name, pads, shape))
                binding.name = alias
        result.append(op)
    assert count == 24
    replace(block, result)


def projections(spec, steps):
    # Keep every attention and convolution shape. Trim only the row-wise
    # 1024 -> 4096 -> 1024 MLPs. The padded suffix is masked before time mixing.
    block = spec.mlProgram.functions['main'].block_specializations['CoreML7']
    result = []
    count = 0
    active = False
    for original in block.operations:
        op = deepcopy(original)
        if op.type == 'linear' and dims(op.outputs[0]) == [1, 188, 4096]:
            assert not active
            alias = 'ff_' + str(count)
            binding = op.inputs['x'].arguments[0]
            result.extend(crop(alias, binding.name, [0, 0, 0], [1, steps, 1024]))
            binding.name = alias
            op.outputs[0].type.tensorType.dimensions[1].constant.size = steps
            active = True
        elif active and op.type == 'silu':
            op.outputs[0].type.tensorType.dimensions[1].constant.size = steps
        elif active and op.type == 'linear':
            assert dims(op.outputs[0]) == [1, 188, 1024]
            op.outputs[0].type.tensorType.dimensions[1].constant.size = steps
            output = op.outputs[0].name
            op.outputs[0].name = alias + '_out'
            op.attributes['name'].immediateValue.tensor.strings.values[0] = alias + '_out'
            result.append(op)
            result.extend(padding(output, alias + '_out', [0, 0, 0, 188-steps, 0, 0], [1, 188, 1024]))
            count += 1
            active = False
            continue
        elif active:
            assert op.type in ('const', 'constexpr_lut_to_dense'), op.type
        result.append(op)
    assert count == 48 and not active
    replace(block, result)


def variant(spec, key):
    if key == 'control':
        return
    if key in ['dispatch', 'branchweights']:
        from conditional import conditional
        conditional(spec, 48, key == 'branchweights')
    elif key == 'adaptive':
        from adaptive import adaptive
        adaptive(spec)
    elif key == 'softmax':
        keep_softmax(spec, 48)
    elif key == 'sum':
        full_reduction(spec, 48)
    elif key == 'projections':
        projections(spec, 48)
    else:
        transform(spec, int(key))
