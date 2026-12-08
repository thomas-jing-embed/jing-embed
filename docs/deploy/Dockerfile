# Jing-Embed — image conteneur OPTIONNELLE.
#
# Le produit reste « un binaire, zéro Docker nécessaire » ; cette image sert uniquement
# aux déploiements qui EXIGENT un conteneur (k8s, plateformes gérées).
#
# Construction (depuis la racine du dépôt, après mvn package) :
#   docker build -f docs/deploy/Dockerfile -t jing-embed:0.2.0 target/quarkus-app
#
# ATTENTION — exposition : le conteneur écoute la BOUCLE LOCALE par défaut (aucun
# 0.0.0.0 ni allow-remote en dur). Pour exposer, UNIQUEMENT derrière un proxy
# authentifié (docs/deploy/nginx.conf), le serveur exige un jeton — sinon il REFUSE
# de démarrer :
#   docker run -p 8848:8848 \
#     -e QUARKUS_HTTP_HOST=0.0.0.0 -e JINGEMBED_ALLOW_REMOTE=true \
#     -e JINGEMBED_API_TOKEN=<jeton> -v jingembed-models:/models jing-embed:0.2.0
# Le jeton protège REST ET MCP (Authorization: Bearer, santé exemptée). L'image n'est
# pas publiée sur un registre public : Chine-first, distribution via les binaires.

# Reproduction : épingler le digest (ou au minimum le tag de patch) de cette base au
# premier build vérifié — une base flottante casse la reproductibilité des chiffres.
FROM eclipse-temurin:21-jre-noble

# curl est requis uniquement par le HEALTHCHECK.
RUN apt-get update -qq \
    && apt-get install -y -qq --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/*

# Utilisateur non-root, répertoire du modèle inscriptible AVANT le VOLUME.
RUN useradd --uid 10001 --create-home --shell /usr/sbin/nologin jingembed \
    && mkdir -p /models && chown 10001:10001 /models
COPY . /opt/jing-embed/
USER 10001

ENV QUARKUS_HTTP_PORT=8848 \
    JINGEMBED_MODEL_DIR=/models
VOLUME /models
EXPOSE 8848

# Flags JVM mesurés (README) : heap borné, mémoire directe bornée, sortie franche sur OOM.
ENTRYPOINT ["java", "-Xms256m", "-Xmx1g", "-XX:MaxDirectMemorySize=512m", \
            "-XX:MaxMetaspaceSize=256m", "-XX:+ExitOnOutOfMemoryError", \
            "-Djava.awt.headless=true", "-jar", "/opt/jing-embed/quarkus-run.jar"]

# start-period 600 s : le premier démarrage télécharge le modèle (~570 Mo) ; la valeur
# reste arbitraire et doit être calibrée par mesure (ExecStartPost systemd fait de même).
HEALTHCHECK --interval=30s --timeout=5s --start-period=600s --retries=3 \
  CMD curl -sf http://127.0.0.1:8848/v1/healthz || exit 1
