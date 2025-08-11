# app/workers/get_and_assign_service_lane_worker.rb
class GetAndAssignServiceLaneWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(response_id)
    # Now you can call the method on the response object
    response = Response.find_by(id: response_id)
    response.get_and_assign_service_lane
  end
end
  