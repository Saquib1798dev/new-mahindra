class LrXapianReindexWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, lr_class)
    lr = lr_class.constantize.find_by(id: lr_id)
    return unless lr

    lr.xapian_reindex
  end
end
