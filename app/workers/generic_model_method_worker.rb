class GenericModelMethodWorker
  include Sidekiq::Worker

  def perform(record_id, record_class, method_name, *args)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.public_send(method_name.to_sym, *args)
  end
end
