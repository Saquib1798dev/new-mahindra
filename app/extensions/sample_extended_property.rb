class SampleExtendedProperty
  
  def custom_manifest_extended_properties(manifest)
    # Values can be constant, method, Proc.
    { package_scan_mandatory: true, can_add_new_pickup_consignments: false, can_add_new_pickup_consignments_from_draft: true,  product_dimension_mandatory: true,  product_dimension_unit: "inches", can_change_payment_mode_for_draft_and_copied_consignments: true, can_enter_payment_mode_for_new_consignments: true}

  end

  def custom_lr_extended_properties(lr)
    # Values can be constant, method, Proc.
    {otp_mandatory: false, signature_mandatory: false, pickup_mandatory_documents: ["LR Copy"], delivery_mandatory_documents: ["POD"], pickup_optional_documents: [], delivery_optional_documents: [], rto_lr_no_generation: true }
  end

  def custom_challan_extended_properties(challan)
    # Values can be constant, method, Proc.
    {extn_can_print: false}
  end

  def custom_lr_analytics_refs(lr)
    # Values can be constant, method, Proc.
    # analytics_ref1 and analytics_ref2 will override system ref1 and ref2 in dwh. Be double careful in overriding that.
    # analytics_ref1-analytics_ref10 is string(255)
    # analytics_ref11-analytics_ref15 is decimal(12,3)
    # analytics_ref16-analytics_ref20 is timestampz.
    {analytics_ref2: :readable_status, analytics_ref3: "Good", analytics_ref4: Proc.new {|l| l.additional_ref_data["container_type"] } ,  analytics_ref11: :weight, analytics_ref16: :created_at}
  end

  def custom_challan_analytics_refs(challan)
    # Values can be constant, method, Proc.
    # analytics_ref1 and analytics_ref2 will override system ref1 and ref2 in dwh. Be double careful in overriding that.
    # analytics_ref1-analytics_ref10 is string(255)
    # analytics_ref11-analytics_ref15 is decimal(12,3)
    # analytics_ref16-analytics_ref20 is timestampz.
    {analytics_ref2: :readable_status, analytics_ref3: "Good", analytics_ref12: Proc.new {|c| c.distance_ran.to_f*1.61 } ,  analytics_ref13: :weight, analytics_ref16: :created_at}
  end

  def custom_invoice_extended_properties(invoice)
    # Values can be constant, method, Proc.
    {extn_can_print: false}
  end

  def custom_reconcile_detail_extended_properties(reconcile_detail)
    # Values can be constant, method, Proc.
    { negative_tolerance:  -1000, positive_tolerance: 1000  }
  end

  def custom_sso_extended_properties(sso)
    { can_complete_task_without_execution: false }
  end

  def custom_market_vehicle_first_auth_extended_properties(mva)
    lane = mva.request&.procurement_lane
    task_type_id = nil
    case
      when lane.is_line_haul_lane? || lane.is_feeder_lane?
        task_type_id = 76
      when lane.is_pickup_lane? || lane.is_delivery_lane?
        task_type_id = 74
    else
        nil
    end
    { extension_task_type_id: task_type_id}
  end

  def custom_market_vehicle_extended_properties(mva)
    lane = mva.request&.procurement_lane
    task_type_id = nil
    case
      when lane.is_line_haul_lane? || lane.is_feeder_lane?
        task_type_id = 78
      when lane.is_pickup_lane? || lane.is_delivery_lane?
        task_type_id = 80
    else
        nil
    end
    { can_generate_second_task: (mva.freight_charge.to_f > 10000 ? true : false), extn_second_level_task_type_id: task_type_id}
  end

end
