# app/workers/get_and_assign_service_lane_worker.rb
class GetAndAssignServiceLaneWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(response_id)
    response = Response.find(response_id)
    response.get_and_assign_service_lane
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "#{self.class.name}: Response not found id=#{response_id} (#{e.class}: #{e.message})"
    raise
  end
end
