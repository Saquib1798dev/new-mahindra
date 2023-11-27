require_relative 'sms_notifier'
require_relative '../../config/initializers/constants'

#### Logging functions
def log_time(message)
  puts "#{$$}: [#{Rails.env}] #{message} at #{Time.current}"
end

def log_start_time(message)
  log_time "#{message} started"
end

def log_end_time(message)
  log_time "#{message} ended"
end

### single threading the task using pid files
THRESHOLD_FOR_NOTIFICATION = 30.minutes

def single_thread(identifier)
  begin
    if lock?(identifier)
      yield
      remove_lock(identifier)
    else
      puts "#{identifier} is already running"
    end
  rescue Exception => e
    remove_lock(identifier)
    raise e
  end
end

def lockfile(identifier)
  Rails.root.join('tmp', 'pids', "#{identifier}.lock")
end

def lock?(identifier)
  return false if running?(identifier)
  begin
    File.open(lockfile(identifier),"w") do |file|
      file.puts $$
    end
  rescue Exception => e
    return false
  end
  true
end

def running?(identifier)
  lockfilename = lockfile(identifier)
  return false unless File.exists?(lockfilename)

  # if file exists, check if it is active pid. also sms if pid is long running
  begin
    pid = File.open(lockfilename, "r") { |file| file.gets&.chomp }
    if active_pid?(pid)
      running_time =  Time.current - File.mtime(lockfilename)
      notify_on_long_running_identifier(identifier, running_time) if running_time > THRESHOLD_FOR_NOTIFICATION
      return true
    else
      File.delete(lockfilename)
      return false
    end
  rescue Exception => e
    return true
  end
end

def active_pid?(pid)
  pid.present? && (`ps --no-heading -p #{pid}`).present?
end

def notify_on_long_running_identifier(identifier, running_time)
   message = "#{Rails.env} long running task #{identifier}, running for #{(running_time/60.0).round} minutes"
   ExceptionNotifier.notify_exception(Exception.new(message), env: Rails.env) if Rails.application.config.shipx_notify_exception
   send_sms_to_all_notification_numbers(message)
end

def send_sms_to_all_notification_numbers(message)
  begin
    Rails.application.config.shipx_exception_sms_recipients.each { |number| SMSNotifier.deliver_sms(message, number, mail_on_fail=true) }
  rescue Exception => e
    puts "problem in sending sms"
    puts e.message
    # eating up exception. not able to send sms should not stop anything
  end
end

def remove_lock(identifier)
  begin
    File.delete(lockfile(identifier))
  rescue Exception => e
    # do nothing
  end
end
