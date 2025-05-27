class PostDataFromBatchHeaderWorker
  include Sidekiq::Worker

  def perform(batch_header_id)
    batch_header = BatchHeader.find_by(id: batch_header_id)
    return unless batch_header

    batch_header.post_data
  end
end
