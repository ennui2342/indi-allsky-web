# Thin layer over upstream indi-allsky's own docker/Dockerfile.gunicorn,
# built from the commit in UPSTREAM_REF (see .github/workflows/build.yml).
# Two additions:
# - expire.sh, so the expiry CronJob can run from the same image as the web pod;
# - wsgi-logging.py, appended to upstream's wsgi.py so the app logs to stderr
#   rather than a syslog socket that doesn't exist in a pod. The build fails if
#   upstream's wsgi.py no longer has the names it relies on (check on upgrade).
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

COPY --chown=allsky:allsky --chmod=755 expire.sh /home/allsky/expire.sh

COPY --chown=allsky:allsky wsgi-logging.py /tmp/wsgi-logging.py
RUN f=/home/allsky/indi-allsky/indi_allsky/wsgi.py \
    && for name in 'LOG_HANDLER_SYSLOG = ' 'indi_allsky_logger = ' 'application = '; do \
         grep -q "^$name" "$f" || { echo "upstream $f changed: no '$name'" >&2; exit 1; }; \
       done \
    && cat /tmp/wsgi-logging.py >> "$f" \
    && rm /tmp/wsgi-logging.py
