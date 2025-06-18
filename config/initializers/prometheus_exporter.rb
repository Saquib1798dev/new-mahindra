# config/initializers/prometheus_exporter.rb
require 'prometheus_exporter/middleware'
require 'prometheus_exporter/instrumentation'
require 'prometheus_exporter/instrumentation/delayed_job'

Rails.application.middleware.unshift PrometheusExporter::Middleware

PrometheusExporter::Instrumentation::Process.start(type: 'web')
PrometheusExporter::Instrumentation::Process.start(type: "master")
PrometheusExporter::Instrumentation::Process.start(type: "delayed_job")
PrometheusExporter::Instrumentation::Process.start(type: "ruby")

PrometheusExporter::Instrumentation::DelayedJob.register_plugin