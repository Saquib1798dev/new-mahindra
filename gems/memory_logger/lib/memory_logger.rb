#bufferlogger
#this was -ActiveSupport::BufferedLogger.class_eval do this solved the  buffer no name error
ActiveSupport::Logger.class_eval do
  def add_with_memory_info(severity, message = nil, progname = nil, &block)
    if defined?(LOG_MEMORY_USAGE) && LOG_MEMORY_USAGE == true
      pid = Process.pid
      memory_usage = `ps -o vsz= -o rss= -p #{pid}`.strip
      message = "#{message} [(RAM: #{memory_usage}) (PID: #{pid})]"
    elsif defined?(LOG_PID_INFO) && LOG_PID_INFO == true
      pid = Process.pid
      message = "#{message} (pid:#{pid})"
    end
    add_without_memory_info(severity, message, progname, &block)
  end

  alias_method_chain :add, :memory_info
end
