import ai.djl.huggingface.tokenizers.HuggingFaceTokenizer;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Arrays;

/**
 * TokenCounts — outil de verification F2 (agent mesure 2026-12-20) : compte les tokens
 * exacts avec la MEME librairie que le serveur (ai.djl.huggingface.tokenizers 0.40.0) et le
 * MEME tokenizer.json local (.models/gpahal-bge-m3-onnx-int8), options identiques au moteur
 * (truncation=false). Affiche les deux variantes (avec/sans jetons speciaux).
 * Usage : java TokenCounts <tokenizer.json> <spec1> [<spec2> ...]   (spec = texte[:n] = repetition)
 */
public class TokenCounts {
    public static void main(String[] args) throws Exception {
        HuggingFaceTokenizer t = HuggingFaceTokenizer.newInstance(Paths.get(args[0]),
                java.util.Map.of("truncation", "false"));
        for (int i = 1; i < args.length; i++) {
            String spec = args[i];
            String text = spec;
            int rep = 1;
            String separator = " ";
            if ("F1".equals(spec)) {
                // Texte F1 identique a probe-trunc-tokens.mjs (concatenation sans separateur).
                text = "年休假应当按照日工资收入计算。";
                rep = 300;
                separator = "";
            } else {
                int colon = spec.lastIndexOf(':');
                if (colon > 0 && spec.substring(colon + 1).matches("\\d+")) {
                    text = spec.substring(0, colon);
                    rep = Integer.parseInt(spec.substring(colon + 1));
                }
            }
            StringBuilder sb = new StringBuilder();
            for (int k = 0; k < rep; k++) {
                if (k > 0) sb.append(separator);
                sb.append(text);
            }
            String full = sb.toString();
            long[] withSpecial = t.encode(full).getIds();
            long[] noSpecial = t.encode(full, false, false).getIds();
            System.out.println("SPEC" + i + " chars=" + full.length()
                    + " noSpecial=" + noSpecial.length
                    + " withSpecial=" + withSpecial.length
                    + " firstIds=" + Arrays.toString(Arrays.copyOf(withSpecial, Math.min(6, withSpecial.length)))
                    + " lastId=" + withSpecial[withSpecial.length - 1]
                    + " noSpecialIds=" + Arrays.toString(Arrays.copyOf(noSpecial, Math.min(8, noSpecial.length))));
        }
    }
}
