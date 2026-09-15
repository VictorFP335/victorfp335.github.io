class TensorStub {
  final List<int> shape;
  TensorStub(this.shape);
}

class Interpreter {
  static Future<Interpreter> fromAsset(String assetName, {InterpreterOptions? options}) async {
    throw UnsupportedError('TFLite is not supported on the Web. Please run on Android/iOS.');
  }

  void close() {}

  void run(Object input, Object output) {}

  List<dynamic> getOutputTensors() => [TensorStub([1, 84, 8400])];
}

class InterpreterOptions {
  int threads = 1;
}
