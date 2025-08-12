class ProposalRequestHeaderAddServiceProvidersWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  def perform(header_id, lane_id, sp_ids)
    header = ProposalRequestHeader.find_by(id: header_id)
    lane = Lane.find_by(id: lane_id)
    return unless header && lane

    header.add_service_providers(lane, sp_ids)
  end
end
