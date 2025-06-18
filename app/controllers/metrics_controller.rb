# app/controllers/metrics_controller.rb
class MetricsController < ActionController::Base
  def show
    require 'prometheus_exporter/server'
    require 'prometheus_exporter/server/delayed_job_collector'

    collector = PrometheusExporter::Server::Collector.new
    collector.register_collector PrometheusExporter::Server::DelayedJobCollector.new

    render plain: collector.prometheus_metrics_text, content_type: 'text/plain'
  end
end
