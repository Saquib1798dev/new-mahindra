class AssignServiceLaneWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
    def perform(lr_id)
      lr = Lr.find_by(id: lr_id)
      if lr.present?
        lr.assign_service_lane
      else
        Rails.logger.error "AssignServiceLaneWorker: Failed to find Event with ID: #{lr_id}"
      end
    rescue StandardError => e
      Rails.logger.error "AssignServiceLaneWorker: Error occurred - #{e.message}"
    end
  end
  