

# --- indi-allsky-web: appended to upstream's indi_allsky/wsgi.py by the Dockerfile ---
# Upstream sends the 'indi_allsky' logger to syslog at /dev/log. Its image
# symlinks /dev/log to /dev/null, but a container runtime mounts its own /dev
# over the image's, so in a pod there is no /dev/log at all and every log
# line becomes a '--- Logging error ---' traceback (FileNotFoundError).
# Send those messages to stderr instead, where kubectl logs and Loki see them.
indi_allsky_logger.removeHandler(LOG_HANDLER_SYSLOG)
LOG_HANDLER_SYSLOG.close()

LOG_HANDLER_STDERR = logging.StreamHandler()
LOG_HANDLER_STDERR.setFormatter(logging.Formatter('[%(asctime)s] [%(levelname)s] %(processName)s-%(process)d %(module)s.%(funcName)s() [%(lineno)d]: %(message)s'))
indi_allsky_logger.addHandler(LOG_HANDLER_STDERR)

# The Flask app logger ('indi_allsky.flask') already writes to stderr through
# gunicorn's handlers (above); stop it propagating to 'indi_allsky' as well, or
# every app message would be printed twice.
application.logger.propagate = False
