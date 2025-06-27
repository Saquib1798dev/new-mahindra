require 'prometheus/client'

PROMETHEUS = Prometheus::Client.registry

ERROR_COUNTER = Prometheus::Client::Counter.new(
  :rails_exceptions_total,
  docstring: 'A counter of unhandled Rails exceptions',
  labels: [:exception, :controller, :action]
)

PROMETHEUS.register(ERROR_COUNTER)