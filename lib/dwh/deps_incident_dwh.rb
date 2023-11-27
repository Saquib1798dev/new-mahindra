class DepsIncidentDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      deps_incidents = DepsIncident.where(id: ids).all

      if deps_incidents.present?
        deps_incidents.each do |deps_incident|
          deps_incident_hash = deps_incident.as_json(only: {}, methods: get_template, root:false)
          deps_incident_hash[:analytics_id] = jobs[deps_incident.id].id if jobs.present? && jobs[deps_incident.id].present?
          output << deps_incident_hash
        end
      end
    end
    output
  end

  def self.get_template
    attributes  = [:id, :shipx_customer_id, :shipx_customer_name]
    attributes += [:lr_id, :lr_number, :lr_status]
    attributes += [:manifest_id, :manifest_number, :manifest_status]
    attributes += [:facility_id, :facility_code, :facility_name]
    attributes += [:incident_type, :package_count, :shortage, :excess, :damaged, :deps_count]
    attributes += [:status, :created_at, :creator_id, :creator_user_name]
    attributes += [:assigned_user_id, :assigned_user_name]
    attributes += [:closed_date, :closing_notes, :reason_for_deps_closing]
    attributes += [:closed_by_id, :closed_by_user_name]
  end

end
