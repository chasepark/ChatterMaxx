abstract interface class BrowserProxy {
  Future<String> executeScript(String script);
  Future<void> load(String url);
}
