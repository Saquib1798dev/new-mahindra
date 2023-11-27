class PodDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      pods = Pod.preload(:lr, :internal_consignment_pod, :company,
      :facility, lr: [:pod_events, :epod_events] ).where(id: ids).all

      if pods.present?
        pods.each do |pod|
          pod_hash = pod.as_json(only: {}, methods: get_template, root:false)
          pod_hash[:analytics_id] = jobs[pod.id].id if jobs.present? && jobs[pod.id].present?
          (1..5).each  do |i|
            pod_hash["internal_lr_#{i}_id"] = pod.internal_lr_id(i)
            pod_hash["internal_lr_#{i}_number"] = pod.internal_lr_number(i)
          end
          output << pod_hash
        end
      end
    end
    output
  end

  def self.get_template
    attributes  = [:id, :shipx_customer_id, :shipx_customer_name]
    attributes += [:lr_id, :lr_number, :lr_status]
    attributes += [:status, :clean_pod, :pod_notes]
    attributes += [:expected_branch_id, :expected_branch_name, :expected_branch_code]
    attributes += [:pod_branch_id, :pod_branch_name, :pod_branch_code]
    attributes += [:current_branch_id, :current_branch_name, :current_branch_code]
    attributes += [:customer_id, :customer_name, :customer_code]
    attributes += [:received_by_commercial_date, :dispatched_date, :closed_date]
    attributes += [:pod_attached_by, :pod_attached_by_company_name, :pod_attached_by_company_id, :pod_attached_by_company_code]
    attributes += [:epod_attached_by, :epod_attached_by_company_name, :epod_attached_by_company_id, :epod_attached_by_company_code, :epod_verified]
    attributes += [:delivery_ba_name]
  end

end
