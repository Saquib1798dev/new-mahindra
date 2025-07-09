# config/initializers/prometheus_exporter.rb
# unless Rails.env == "testing"
  require 'prometheus_exporter/middleware'
  require 'prometheus_exporter/instrumentation'
  require 'prometheus_exporter/instrumentation/delayed_job'
  require 'socket'


  Rails.application.middleware.unshift PrometheusExporter::Middleware

  HOST_NAME = Socket.gethostname

  RAILS_PROCESS_TYPE =
    if defined?(PhusionPassenger)
      "passenger"
    elsif $PROGRAM_NAME.include?('delayed_job')
      "delayed_job"
    elsif $PROGRAM_NAME.include?('rake') || ARGV.include?('jobs:work')
      "delayed_job"
    elsif $PROGRAM_NAME.include?('/home/sandeep/.rbenv/versions/2.4.10/bin/rake')
      "rake"
    elsif $PROGRAM_NAME.include?('rails') || ARGV.include?('script/rails')
      "web"
    elsif $PROGRAM_NAME.include?('script/rails') && ARGV.include?('c')
      "ruby"
    else
      "unknown"
    end

  Rails.logger.info "Booting via:  #{HOST_NAME}, #{$PROGRAM_NAME}, #{RAILS_PROCESS_TYPE}, #{ARGV}"
  PrometheusExporter::Instrumentation::Process.start(type: "#{RAILS_PROCESS_TYPE}", labels: { host_name: "#{HOST_NAME}" })
  PrometheusExporter::Instrumentation::DelayedJob.register_plugin
# end