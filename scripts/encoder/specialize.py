"""Research only. Restrict attention to a known padded time axis in the *same* v3 encoder."""
from copy import deepcopy
from importlib.util import find_spec
from pathlib import Path
import hashlib
import os
import shutil
import sys

# Load just the generated protobuf schema, without any inference or conversion runtime.
sys.path.insert(0, str(Path(find_spec('coremltools').origin).parent))
from proto import MIL_pb2 as mil, Model_pb2 as coreml  # noqa: E402

graph_hash = 'cfec08b0fb04d25f7f61203e02571091e53d22fc85c47c5cc9699019d2ab0d2a'
weight_hash = 'e2020f323703477a5b21d7c2d282c403e371afb5962e79877e3033e73ba6f421'
manifest_hash = 'ec703dd35ef85ec43965835943b1ea621fd3005257e2c74efee405eceaba8f1e'


def checked(file, expected):
    sha = hashlib.sha256()
    with file.open('rb') as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b''):
            sha.update(chunk)
    if sha.hexdigest() != expected:
        raise ValueError('unexpected source file ' + file.name)
    return file


def dims(value):
    return [d.constant.size for d in value.type.tensorType.dimensions]


def resize(value, mapping):
    for dim in value.type.tensorType.dimensions:
        if dim.constant.size in mapping:
            dim.constant.size = mapping[dim.constant.size]


def array_type(value, dtype, shape):
    target = value.type.tensorType
    target.dataType = dtype
    target.rank = len(shape)
    for size in shape:
        target.dimensions.add().constant.size = size


def operation(kind, name):
    op = mil.Operation(type=kind)
    op.outputs.add().name = name
    array_type(op.attributes['name'], mil.STRING, [])
    op.attributes['name'].immediateValue.tensor.strings.values.append(name)
    return op


def crop(name, source, start, size):
    for label, values in [('begin', start), ('size', size)]:
        spec = operation('const', name + '_' + label)
        array_type(spec.outputs[0], mil.INT32, [len(values)])
        value = spec.attributes['val']
        value.type.CopyFrom(spec.outputs[0].type)
        value.immediateValue.tensor.ints.values.extend(values)
        yield spec
    op = operation('slice_by_size', name)
    array_type(op.outputs[0], mil.FLOAT16, size)
    for label, binding in [('x', source), ('begin', name + '_begin'), ('size', name + '_size')]:
        op.inputs[label].arguments.add().name = binding
    yield op


def transform(spec, steps):
    assert 1 < steps < 188
    function = spec.mlProgram.functions['main']
    block = function.block_specializations['CoreML7']
    assert len(block.operations) == 3398
    assert list(spec.description.output[0].type.multiArrayType.shape) == [1, 1024, 188]
    spec.description.output[0].type.multiArrayType.shape[-1] = steps
    mapping = {188: steps, 196: steps+8, 375: 2*steps-1, 376: 2*steps}
    new_ops = []
    after_front = False
    positions = set()
    adjusted = 0
    for source in block.operations:
        op = deepcopy(source)
        name = op.outputs[0].name
        if not after_front:
            # Leave the entire subsampling network intact, even its padded halo.
            if name == 'input_17_cast_fp16':
                assert op.type == 'reshape' and dims(op.outputs[0]) == [1, 188, 4096]
                op.outputs[0].name = 'full_frontend'
                op.attributes['name'].immediateValue.tensor.strings.values[0] = 'full_frontend'
                new_ops.append(op)
                new_ops.extend(crop(name, 'full_frontend', [0, 0, 0], [1, steps, 4096]))
                after_front = True
            else:
                new_ops.append(op)
            continue
        if op.type == 'constexpr_lut_to_dense':
            # Never change a palette or index. Take the centered relative-position
            # lookup from the original dense constant when it is used.
            if dims(op.outputs[0]) == [1, 8, 128, 375]:
                positions.add(name)
            new_ops.append(op)
            continue
        if op.type == 'matmul' and op.inputs['y'].arguments[0].name in positions:
            binding = op.inputs['y'].arguments[0]
            alias = 'position_' + str(adjusted)
            new_ops.extend(crop(alias, binding.name, [0, 0, 0, 188-steps], [1, 8, 128, 2*steps-1]))
            binding.name = alias
            adjusted += 1
        if op.type == 'const':
            value = op.attributes['val']
            tensor = value.immediateValue.tensor
            if name == 'expand_dims_0':
                assert list(tensor.ints.values) == list(range(188))
                del tensor.ints.values[steps:]
            elif name == 'const_7':
                assert len(tensor.bools.values) == 188**2 and all(tensor.bools.values)
                del tensor.bools.values[steps**2:]
            elif tensor.ints.values:
                values = tensor.ints.values
                values[:] = [mapping.get(i, i) for i in values]
            resize(value, mapping)
        for out in op.outputs:
            resize(out, mapping)
        new_ops.append(op)
    assert after_front and adjusted == len(positions) == 24
    encoded = lambda seq: [op.SerializeToString(deterministic=True) for op in seq if op.type == 'constexpr_lut_to_dense']
    assert encoded(block.operations) == encoded(new_ops)
    del block.operations[:]
    block.operations.extend(new_ops)
    assert len(block.operations) == 3473
    print('Verified all 294 original palette operations and 24 centered relative-position ranges')


def specialize(source, model, dest, steps):
    graph = checked(source / 'model.mlmodel', graph_hash)
    manifest = checked(source / 'Manifest.json', manifest_hash)
    weights = checked(model / 'Encoder.mlmodelc/weights/weight.bin', weight_hash)
    spec = coreml.Model()
    spec.ParseFromString(graph.read_bytes())
    from variants import variant
    variant(spec, str(steps))
    directory = dest / 'Data/com.apple.CoreML'
    (directory / 'weights').mkdir(parents=True)
    shutil.copyfile(manifest, dest / 'Manifest.json')
    (directory / 'model.mlmodel').write_bytes(spec.SerializeToString(deterministic=True))
    try:
        os.link(weights, directory / 'weights/weight.bin')
    except OSError:
        shutil.copyfile(weights, directory / 'weights/weight.bin')


if __name__ == '__main__':
    specialize(Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), sys.argv[4])
