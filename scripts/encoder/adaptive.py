"""Same model interface and blob, bounded symbolic slicing of masked rows."""
from copy import deepcopy
from conditional import ops
from specialize import array_type, mil, operation, dims
from variants import projections, replace


def ints(name, data):
    op = operation('const', name)
    array_type(op.outputs[0], mil.INT32, [len(data)])
    value = op.attributes['val']
    value.type.CopyFrom(op.outputs[0].type)
    value.immediateValue.tensor.ints.values.extend(data)
    return op


def pair(kind, name, x, y, count=1):
    op = operation(kind, name)
    array_type(op.outputs[0], mil.INT32, [count])
    op.inputs['x'].arguments.add().name = x
    op.inputs['y'].arguments.add().name = y
    return op


def schedule():
    yield ints('stride', [16])
    yield ints('rounding', [15])
    yield ints('limit', [188])
    yield pair('add', 'biased', 'encoder_length', 'rounding')
    yield pair('floor_div', 'blocks', 'biased', 'stride')
    yield pair('mul', 'aligned', 'blocks', 'stride')
    yield pair('minimum', 'width', 'aligned', 'limit')
    yield pair('sub', 'suffix', 'limit', 'width')


def dynamic(value, index):
    dim = value.type.tensorType.dimensions[index]
    dim.unknown.variadic = False


def adaptive(spec):
    projections(spec, 48)
    block = ops(spec)
    result = []
    for original in block.operations:
        op = deepcopy(original)
        name = op.outputs[0].name
        if name.startswith('ff_') and name.endswith('_size'):
            continue
        if op.type == 'const' and name.endswith('_pads'):
            continue
        if op.type == 'slice_by_size':
            op.inputs['size'].arguments[0].name = 'mlp_shape'
        if op.type == 'pad' and dims(op.outputs[0]) == [1,188,1024]:
            op.inputs['pad'].arguments[0].name = 'mlp_padding'
        for out in op.outputs:
            if dims(out) in [[1,48,1024], [1,48,4096]]:
                dynamic(out, 1)
        result.append(op)
        if name == 'encoder_length':
            result.extend(schedule())
            result.extend([
                ints('length_axis', [0,1,0]),
                ints('pad_axis', [0,0,0,1,0,0]),
                ints('full_width', [1,0,1024]),
                pair('mul', 'time_axis', 'width', 'length_axis', 3),
                pair('add', 'mlp_shape', 'full_width', 'time_axis', 3),
                pair('mul', 'mlp_padding', 'suffix', 'pad_axis', 6),
            ])
    replace(block, result)
