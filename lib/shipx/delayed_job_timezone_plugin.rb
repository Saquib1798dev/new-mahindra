require 'delayed_job'

class DelayedJobTimezonePlugin < Delayed::Plugin

  callbacks do |lifecycle|

    lifecycle.before(:enqueue) do |job|
      job.shipx_time_zone=Time.zone.name
    end

    lifecycle.before(:invoke_job) do |job|
      Time.zone = job.shipx_time_zone || Rails.application.config.time_zone # Getting from config for jobs created before this feature
    end

  end

end

Delayed::Worker.plugins << DelayedJobTimezonePlugin
