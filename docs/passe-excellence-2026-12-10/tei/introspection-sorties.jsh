// introspection-sorties.jsh — JShell : imprime les noms ET les shapes des sorties ONNX
// du modèle int8 (étape 0 de la spec v0.3 — jamais deviner une shape).
// Usage (après téléchargement du modèle) :
//   jshell --class-path ".m2repo/com/microsoft/onnxruntime/onnxruntime/1.32.0/onnxruntime-1.32.0.jar" docs/passe-excellence-2026-12-10/tei/introspection-sorties.jsh
import ai.onnxruntime.*;
import java.nio.file.*;
var env = OrtEnvironment.getEnvironment();
var session = env.createSession(Path.of("docs/passe-excellence-2026-12-10/data/introspection/model_quantized.onnx").toString());
System.out.println("=== INPUTS ===");
System.out.println(session.getInputNames());
System.out.println("=== OUTPUTS (nom -> shape/dtype) ===");
for (String n : session.getOutputNames()) {
    var info = session.getOutputInfo().get(n);
    System.out.println(n + " -> " + info);
}
/exit
