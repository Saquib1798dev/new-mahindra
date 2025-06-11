require 'shipx/sms_notifier'
class DelayedJobSMSSender
  AVOID_NOTIFICATION_EXPR = [/sms_failed/]

  class << self 
    def send_error_notification(job)
      send_sms_notification job_error_message(job)
    end

    def send_failure_notification(job)
      message = job_failure_message(job)
      send_sms_notification(message) if !message.include?('ActiveRecord::RecordNotFound, class:')
    end

    def send_reserve_error(error)
      send_sms_notification job_reserve_message(error)
    end

    def send_sms_notification(sms_message) 
      puts sms_message
      numbers = Rails.application.config.shipx_exception_sms_recipients
      numbers.each do |number|
        begin
          SMSNotifier.deliver_sms(sms_message, number, mail_on_fail=true)
        rescue 
        end
      end
    end
  
    def job_error_message(job)
      sms_message = "#{Rails.env} #{job.id}:#{display_name(job)} errored out "
      sms_message += job.last_error[0..(150-sms_message.length)] if sms_message.length < 150
      sms_message
    end
    
    def job_failure_message(job)
      sms_message = "#{Rails.env} #{job.id}:#{display_name(job)} failed "
      sms_message += job.last_error[0..(150-sms_message.length)] if sms_message.length < 150
      sms_message
    end

    def job_reserve_message(e)
      sms_message = "#{Rails.env} Exception in delayed_job reserve "
      sms_message += e.message[0..(150-sms_message.length)] if sms_message.length < 150
      sms_message
    end

    def display_name(job)
      job.payload_object.try(:display_name)
    rescue
      "no_display_name"
    end

    def avoid_exception_notification?(job)
      return true if job.blank? || job.handler.blank? || job.last_error.blank?
      return AVOID_NOTIFICATION_EXPR.detect { |expr| job.last_error.match(expr) || job.handler.match(expr) }
    end
  end
end

class Delayed::Job
  def self.recover_from(error)
    DelayedJobSMSSender.send_reserve_error(error)
  end
end

Delayed::Backend::ActiveRecord.configure do |config|
  config.reserve_sql_strategy = :default_sql # default is still :optimized_sql
end

#hack monkey patching out the 'perf improvement'. later versions we can use config.reserve_sql_strategy = :default_sql 
# https://github.com/collectiveidea/delayed_job_active_record/issues/63
# https://github.com/collectiveidea/delayed_job_active_record/pull/111
#module Delayed
#  module Backend
#    module ActiveRecord
#      class Job
#        def self.reserve_with_scope(ready_scope, worker, now)
#          reserve_with_scope_using_default_sql(ready_scope, worker, now)
#        end
#      end
#    end
#  end
#end

module DelayedJobPerformableMethodExtension
  def reschedule_at(time_now, attempts)
    time_now + (attempts ** 4).seconds + 5.seconds
  end
end

Delayed::PerformableMethod.send(:include, DelayedJobPerformableMethodExtension)


class DelayedJobNotifierPlugin < Delayed::Plugin
  callbacks do |lifecycle|
    lifecycle.after(:error) do |worker, job|
      DelayedJobSMSSender.send_error_notification(job) if job.attempts % 4 == 0 && !DelayedJobSMSSender.avoid_exception_notification?(job)
    end

    lifecycle.after(:failure) do |worker, job|
      DelayedJobSMSSender.send_failure_notification(job)
    end
    
    lifecycle.before(:perform) do |worker, job|
      @shipx_time = Time.current
    end
    
    lifecycle.after(:perform) do |worker, job|
      time_taken = Time.current - @shipx_time
      unless job.failed? || time_taken < 1.0
        str = Array.new.tap do |arr|
          arr << "time taken for process"
          po = job.payload_object
          if po.present?
            arr << po.display_name if po.respond_to?(:display_name)
            arr << po.object.id if po.object.present? && po.object.respond_to?(:id)
            arr << po.args if po.respond_to?(:args)
            arr << time_taken
          end
        end.join(": ")
        worker.say str
      end
    end
  end

end

Delayed::Worker.plugins << DelayedJobNotifierPlugin
