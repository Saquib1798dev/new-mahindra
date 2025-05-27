class FailingWorker
  include Sidekiq::Worker
  def perform(*args)
    puts "FailingWorker running with args: #{args.inspect}"
    raise "Intentional failure for testing"
  end
end