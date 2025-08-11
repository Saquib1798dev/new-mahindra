class CheckPgStatusWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, class_name, flag)
    klass = class_name.safe_constantize
    return unless klass

    record = klass.find_by(id: record_id)
    return unless record

    record.check_pg_status(flag)
  end
end
