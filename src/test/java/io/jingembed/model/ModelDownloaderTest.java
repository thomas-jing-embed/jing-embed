package io.jingembed.model;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

public class ModelDownloaderTest {

    @Test
    void huggingFaceUrlRevisionsParDefaut() {
        assertEquals("https://huggingface.co/BAAI/bge-m3/resolve/main/onnx/model.onnx",
                ModelDownloader.resolveUrl("https://huggingface.co", "BAAI/bge-m3", "onnx/model.onnx", ""));
    }

    @Test
    void huggingFaceUrlTrailingSlash() {
        assertEquals("https://huggingface.co/BAAI/bge-m3/resolve/main/config.json",
                ModelDownloader.resolveUrl("https://huggingface.co/", "BAAI/bge-m3", "config.json", null));
    }

    @Test
    void huggingFaceUrlRevisionEpinglee() {
        assertEquals("https://huggingface.co/gpahal/bge-m3-onnx-int8/resolve/2b34e84df040034d4b9eabb62383a87c18955822/model_quantized.onnx",
                ModelDownloader.resolveUrl("https://huggingface.co", "gpahal/bge-m3-onnx-int8",
                        "model_quantized.onnx", "2b34e84df040034d4b9eabb62383a87c18955822"));
    }

    @Test
    void modelScopeUrl() {
        assertEquals("https://modelscope.cn/api/v1/models/BAAI/bge-m3/repo?Revision=master&FilePath=onnx/model.onnx",
                ModelDownloader.resolveUrl("https://modelscope.cn", "BAAI/bge-m3", "onnx/model.onnx", ""));
    }

    @Test
    void modelScopeUrlRevisionEpinglee() {
        assertEquals("https://modelscope.cn/api/v1/models/BAAI/bge-m3/repo?Revision=e44369c5&FilePath=onnx/model.onnx",
                ModelDownloader.resolveUrl("https://modelscope.cn", "BAAI/bge-m3", "onnx/model.onnx", "e44369c5"));
    }
}
