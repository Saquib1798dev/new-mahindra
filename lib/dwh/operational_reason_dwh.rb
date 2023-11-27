class OperationalReasonDwh
    def self.list(jobs, chunk_size=200)
      output = []
      jobs.keys.each_slice(chunk_size) do |ids|
      opReasons = OperationalReason.preload([{event: [:creator, {event_location_facility: :company}]}, :operationable]).where(id: ids).all 
        if opReasons.present?
          opReasons.each do |reason|
            reason_hash = reason.as_json(only: {}, methods: get_template, root: false)
            reason_hash[:analytics_id] = jobs[reason.id].id if jobs.present? && jobs[reason.id].present?
            output << reason_hash
          end
        end
      end
      output
    end
  
    def self.get_template
      parent_attributes = [:id, :reason_code, :event_id, :operationable_id, :description]
      parent_attributes += [:operationable_type, :operationable_number, :shipx_customer_id,:shipx_customer_name]
      parent_attributes += [:reason_code_id, :event_creator_name, :event_creator_email, :event_occurred_at, :event_created_at]
      parent_attributes += [:event_location, :event_reported_by, :event_lat, :event_lng, :event_type ]
      return parent_attributes
    end
end
