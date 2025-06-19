class SapProvision
  attr_accessor :transport_order, :request_for_type2

  class << self
    def mll
      @mll ||= Company.find_by_id(2)
    end

    def mlln
      @mlln ||= Company.find_by_id(6600)
    end

    def mnm_ib
      @mnm_ib ||= Company.find_by_id(461511)
    end

    def mnm_ob
      @mnm_ob ||= Company.find_by_id(485033)
    end

    def get_cost_transport_order_for(shipment)
      Rails.logger.info "SAP Provision 17 : #{shipment.inspect}"
      get_buy_side_linked_shipment(shipment).cost_contributers.where(is_delivery: true).last.try(:cost_contributer)
    end

    def get_buy_side_linked_shipment(shipment)
      Rails.logger.info "SAP Provision 18 : #{shipment.inspect}"
      if shipment.is_a?(Lr) && shipment.outsourced_lr.try(:service_provider_id) == mlln.id
        Rails.logger.info "SAP Provision 19 : #{shipment.inspect}"
        shipment.outsourced_lr
      elsif shipment.is_a?(Lr) && shipment.secondary_transport_order.is_a?(VehicleOrder)
        Rails.logger.info "SAP Provision 20 : #{shipment.inspect}"
        shipment.secondary_transport_order.challan
      else
        shipment
      end
    end

    def can_manage_provision?(provision_detail)
      can_create_provision?(provision_detail) || can_revise_provision?(provision_detail)
    end

    def can_create_provision?(provision_detail=nil)
      return true if provision_detail.blank?
      [ProvisionDetail::REVISED, ProvisionDetail::CLOSED, ProvisionDetail::ETA_FAILED, ProvisionDetail::ETA_SUBMITTED].include?(provision_detail.status)
    end

    def can_revise_provision?(provision_detail)
      return false if provision_detail.blank?
      ![ProvisionDetail::REQUEST_FOR_REVISE, ProvisionDetail::REVISED].include?(provision_detail.status) && !is_type2?(provision_detail)
    end

    def is_type2?(provision_detail)
      [SapProvision::Create::RR_TYPE2_DT, SapProvision::Create::CP_TYPE2_DT].include?(provision_detail&.ref1)
    end
  end

  def can_custom_manage_provision(obj)
    Rails.logger.info "SAP Provision 0023 Inside can_custom_manage_provision #{obj.inspect}"
    flag = false
    if obj.service_provider_id.in?([SapProvision.mll.id, SapProvision.mnm_ib.try(:id), SapProvision.mnm_ob.try(:id)])
      flag = obj.shipper.revenue_provision_required? && SapProvision.can_manage_provision?(obj.current_provision_detail)
    elsif obj.shipper_id == SapProvision.mlln.id
      flag = can_custom_manage_network_provision(obj)
    elsif obj.shipper_id.in?([SapProvision.mll.id, SapProvision.mnm_ib.try(:id), SapProvision.mnm_ob.try(:id)])
      Rails.logger.info "SAP Provision 1234 Inside can_custom_manage_provision #{obj.inspect}"
      flag = (obj.revenue_contributers.present? && obj.revenue_contributers.map(&:revenue_contributer).detect{|lr| can_custom_manage_revenue_based_buy_side_provision(lr) }.present?) ### need to stop for 3 case.
      
      if (obj.is_a?(Challan) && !obj.requestable.is_a?(Quote)) && !obj.requestable.is_a?(Lr)
        consignment_type = obj&.requestable.lrs.map{|i| i&.transport_order_extension.try(:consignment_type)}
        if consignment_type.present? && consignment_type.include?("MULTILEG")
          Rails.logger.info "SAPProvision 0024"

          flag = true
        end
      elsif (obj.is_a?(Lr) && obj&.requestable.present? && !obj.requestable.is_a?(Quote))  && (obj&.requestable&.try(:line_haul?) || obj&.manifests&.last.try(:line_haul?))
        consignment_type = obj&.requestable.lrs.map{|i| i&.transport_order_extension.try(:consignment_type)}
        if consignment_type.present? && consignment_type.include?("MULTILEG")
          Rails.logger.info "SAPProvision 0024"

          flag = true
        end
      end
    end
    Rails.logger.info "SAP Provision: TO ID #{obj.id} Custom Manage Provision Flag --> #{flag}"
    {can_custom_manage_provision: flag}
  end

  def can_custom_manage_network_provision(obj, cost=nil)
    if obj.is_a?(Challan)
      if obj.is_delivery_trip
        obj.revenue_contributers.present? && obj.revenue_contributers.map{|rc| rc.revenue_contributer.is_a?(VehicleOrder) ? rc.revenue_contributer.revenue_contributers.map(&:revenue_contributer) : rc.revenue_contributer}.flatten.compact.map(&:master_lr).detect{|lr| can_custom_manage_revenue_based_buy_side_provision(lr, cost) }.present?
      else
        obj.shipper.revenue_provision_required? && SapProvision.can_manage_provision?(obj.current_provision_detail)
      end
    elsif obj.is_a?(AttachedVehicleOrder)
      if obj.transport_orders.all?{|to| to.is_a?(Challan) && to.is_delivery_trip }
        obj.transport_orders.detect{|ch| can_custom_manage_network_provision(ch, obj) }.present?
      else
        obj.shipper.revenue_provision_required? && SapProvision.can_manage_provision?(obj.current_provision_detail)
      end
    elsif obj.is_a?(Lr)
      lr = obj.revenue_contributers.map(&:revenue_contributer).last.try(:master_lr)
      lr.present? ? can_custom_manage_revenue_based_buy_side_provision(lr, cost) : false
    end
  end

  def can_custom_manage_revenue_based_buy_side_provision(lr, cost=nil)
    return false unless lr.shipper.try(:revenue_provision_required?)
    return lr.can_manage_provision?(request_for_type2) if lr.current_provision_detail.blank?
    challan = cost.presence || SapProvision.get_cost_transport_order_for(lr)
    if lr.current_provision_detail.cost_provision_detail.blank?
      Rails.logger.info "SAP Provision 1235 Inside can_custom_manage_provision #{challan&.get_provision_transaction_date}"
      challan.present? && (challan.get_provision_transaction_date.present? || SapProvision.is_type2?(lr.current_provision_detail))
    elsif challan.present? && lr.current_provision_detail.cost_provision_detail.transport_order_id != challan.id
      Rails.logger.info "SAP Provision 1236 Inside can_custom_manage_provision #{lr.current_provision_detail.cost_provision_detail.transport_order_id.inspect}"
      true
    else
      Rails.logger.info "SAP Provision 1237 Inside can_custom_manage_provision #{lr.current_provision_detail.cost_provision_detail.inspect}"
      SapProvision.can_manage_provision?(lr.current_provision_detail.cost_provision_detail)
    end
  end

  def manage_provision(event)
    Rails.logger.info "SAP Provision 01 : Inside manage_provision event : #{event.inspect}"
    @transport_order = event.try(:[], :transport_order)
    @request_for_type2 = event.try(:[], :force)
    Rails.logger.info "SAP Provision 127 : request_for_type2 : #{@request_for_type2.inspect}"
    return if transport_order.blank?
    return if !is_valid?
    Rails.logger.info "SAP Provision: TO ID #{transport_order.id} Manage Provision Started --> #{Time.now}"
    if transport_order.service_provider_id.in?([SapProvision.mll.id, SapProvision.mnm_ib.try(:id),SapProvision.mnm_ob.try(:id)])
      Rails.logger.info "SAP Provision 009 : manage_sell_side_provision : #{transport_order.id}"
      @consignment_type = nil
      if transport_order.is_a?(Lr)
        @consignment_type = transport_order&.transport_order_extension.try(:consignment_type)
        Rails.logger.info "SAP Provision 0010 : consignment_type : #{@consignment_type&.inspect}"
      end
      Rails.logger.info "SAP Provision 0012 : consignment_type : #{@consignment_type&.inspect}"
      if @consignment_type.present? && @consignment_type.include?("MULTILEG")
        if transport_order&.manifests.present? && transport_order&.manifests.any?{|i| i.delivery?}
          Rails.logger.info "SAP Provision 0014 : #{@consignment_type&.inspect}"
          Rails.logger.info "SAP Provision 0015 : #{transport_order&.inspect}"
          manage_sell_side_provision
        end
      else
        Rails.logger.info "SAP Provision 0013 : #{@consignment_type&.inspect}"
        manage_sell_side_provision
      end
    elsif transport_order.shipper_id.in?([SapProvision.mll.id, SapProvision.mnm_ib.try(:id), SapProvision.mnm_ob.try(:id)])
      Rails.logger.info "SAP Provision 03 : manage_buy_side_provision : #{transport_order.id}"
      @consignment_type = nil
      if transport_order&.requestable.present? && transport_order&.requestable.is_a?(Lr)
        @consignment_type = transport_order&.requestable.transport_order_extension.try(:consignment_type)
        Rails.logger.info "SAP Provision 033456 : consignment_type : #{@consignment_type&.inspect}"
      elsif transport_order&.requestable.present? && transport_order&.requestable.is_a?(Manifest)
        @consignment_type = transport_order&.requestable.lrs.map{|i| i&.transport_order_extension.try(:consignment_type)}
        Rails.logger.info "SAP Provision 033455 : consignment_type : #{@consignment_type&.inspect}"
      end
      Rails.logger.info "SAP Provision 0333 : consignment_type : #{@consignment_type&.inspect}"
      if @consignment_type.blank? || @consignment_type.nil?
        Rails.logger.info "SAP Provision 00335 : #{@consignment_type&.inspect}"
        manage_buy_side_provision
      elsif @consignment_type.present? && @consignment_type.include?("MULTILEG")
        if transport_order.is_a?(Challan)
          Rails.logger.info "SAP Provision 00336 : #{@consignment_type&.inspect}"
          manage_network_buy_side_provision
        elsif (transport_order.is_a?(Lr) && transport_order&.requestable.try(:line_haul?))
          Rails.logger.info "SAP Provision 00337 : #{transport_order&.inspect}"
          manage_network_buy_side_provision
        end
      else
        Rails.logger.info "SAP Provision 000337 neither multileg nor Regular : #{@consignment_type&.inspect}"
        manage_buy_side_provision
      end
    elsif transport_order.shipper_id == SapProvision.mlln.id
      Rails.logger.info "SAP Provision 04 : manage_network_buy_side_provision : #{transport_order.id}"
      manage_network_buy_side_provision
    end
    Rails.logger.info "SAP Provision: TO ID #{transport_order.id} Manage Provision Ended --> #{Time.now}"
  end

  def is_valid?
    if transport_order.provision_details.blank?
      transport_order.automatic_charge_computation_required? && !transport_order.foc? && transport_order.edit_charge?
    else
      Rails.logger.info "SAP Provision: TO ID #{transport_order&.id} PD #{transport_order&.current_provision_detail&.id} status --> #{transport_order&.current_provision_detail&.status}"
      true
      #Tempory commented
      #transport_order.current_provision_detail.completed? || ProvisionDetail::FAILED.include?(transport_order.current_provision_detail.status)
    end
  end

  def close_provision(event)
    @transport_order = event.try(:[], :transport_order)
    return if transport_order.blank? || transport_order.provision_details.blank?
    return unless transport_order.can_close_provision?
    Rails.logger.info "SAP Provision: TO ID #{transport_order.id} PD #{transport_order.current_provision_detail&.id} status --> #{transport_order.current_provision_detail&.status} ( Close Provision Started ) --> #{Time.now}"
    SapProvision::Close.new(transport_order.current_provision_detail).close_provision
  end

  def manage_sell_side_provision
    Rails.logger.info "SAP Provision 05 : Inside manage_sell_side_provision : #{transport_order.id}"
    return unless transport_order.shipper.revenue_provision_required?
    current_pd = transport_order.current_provision_detail
    Rails.logger.info "SAP Provision: TO ID #{transport_order.id} status--> #{transport_order.state} PD ID--> #{current_pd.try(:id)} PD status --> #{current_pd.try(:status)} Manage Sell Side Provision started --> #{Time.now}"
    if SapProvision.can_create_provision?(current_pd)
      Rails.logger.info "SAP Provision 07 : Current_pd : #{current_pd}"
      Rails.logger.info "SAP Provision 209 : request_for_type2 : #{request_for_type2.inspect}"
      SapProvision::Create.new(transport_order, nil, request_for_type2).create_provision
    else
      Rails.logger.info "SAP Provision 07 else : Current_pd : #{current_pd}"
      SapProvision::Revise.new(current_pd).revise_provision
    end
  end

  def manage_buy_side_provision
    Rails.logger.info "SAP Provision: TO ID #{transport_order.id} status--> #{transport_order.state} Manage Buy Side Provision started --> #{Time.now}"
    revenues = transport_order.revenue_contributers.map(&:revenue_contributer).compact.uniq.select{|lr| can_custom_manage_revenue_based_buy_side_provision(lr) }
    revenues.each do |lr|
      Rails.logger.info "SAP Provision: TO ID #{lr.id} status--> #{lr.state} Manage Buy Side Provision started for Lr --> #{Time.now}"
      if SidekiqWorker.is_worker_active?(ManageSellBasedBuySideProvisionWorker)
        Rails.logger.info("SapProvision---manage_buy_side_provision---ManageSellBasedBuySideProvisionWorker---")
        ManageSellBasedBuySideProvisionWorker.set(queue: 'provision').perform_async(lr.id)
      else
        Rails.logger.info("SapProvision---manage_buy_side_provision---DelayedJob---")
        self.send_later_with_options({queue: 'provision'}, :manage_sell_based_buy_side_provision_for, lr)
      end
    end
  end

  def manage_sell_based_buy_side_provision_for(lr, cost_challan=nil)
    Rails.logger.info "SAP Provision Inside manage_sell_based_buy_side_provision_for lr : #{lr.inspect}, cost_challan : #{cost_challan.inspect}"
    cost_pd = lr.current_provision_detail.try(:reload).try(:cost_provision_detail)

    if cost_pd.blank? or cost_pd.nil?
      cost_pd = lr.provision_details&.last.try(:cost_provision_detail).try(:transport_order).try(:current_provision_detail)
    end

    Rails.logger.info "SAP Provision: TO ID #{lr.id} status--> #{lr.state} Cost PDS [#{cost_pd.try(:transport_order).try(:provision_details).to_a.map{|pd| "#{pd.id} | #{pd.status}"}.join(', ')}] Manage Buy Side Provision started for Lr --> #{Time.now}"
    if SapProvision.can_create_provision?(cost_pd)
      Rails.logger.info "SAP Provision: TO ID #{lr.id} status--> #{lr.state} PD #{cost_pd.try(:id)} status #{cost_pd.try(:status)} Created Buy Side Provision started for Lr --> #{Time.now}"
      Rails.logger.info "SAP Provision: 232 request_for_type2: #{request_for_type2&.inspect}"
      SapProvision::Create.new(lr, cost_challan, request_for_type2).create_provision
    elsif cost_pd.transport_order_id != SapProvision.get_cost_transport_order_for(lr).try(:id)
      Rails.logger.info "SAP Provision: TO ID #{lr.id} status--> #{lr.state} PD #{cost_pd.try(:id)} status #{cost_pd.try(:status)} Revise Buy Side Provision started for Lr because Delivery challan changed to #{SapProvision.get_cost_transport_order_for(lr).try(:id)}--> #{Time.now}"
      cost_pd.update_attributes(status: ProvisionDetail::REQUEST_FOR_REVISE)
      Rails.logger.info "SAP Provision :: cos_pd : #{cost_pd.inspect} before post_data !!!!!!!!"
      cost_pd.post_data
    else
      Rails.logger.info "SAP Provision: TO ID #{lr.id} status--> #{lr.state} PD #{cost_pd.try(:id)} status #{cost_pd.try(:status)} Revise Buy Side Provision started for Lr --> #{Time.now}"
      SapProvision::Revise.new(cost_pd).revise_provision
    end
  end

  def manage_network_buy_side_provision
    Rails.logger.info "SAP Provision Inside : manage_network_buy_side_provision 001"
    revenues, cost = get_revenues_network_buy_side_provision
    Rails.logger.info "SAP Provision Inside : manage_network_buy_side_provision 002 Revenue : #{revenues.inspect} , Cost : #{cost.inspect}"
    if revenues.present? && transport_order&.requestable.present? && !transport_order&.requestable.try(:line_haul?) && !transport_order&.requestable.try(:pickup?)
      Rails.logger.info "SAP Provision Inside manage_network_buy_side_provision 003: #{revenues.inspect}"
      revenues.each do |lr|
        Rails.logger.info "SAP Provision: TO ID #{lr.id} status--> #{lr.state} Cost Challan# #{cost.try(:id)} Manage Network Provision started for Lr --> #{Time.now}"
        if SidekiqWorker.is_worker_active?(ManageSellBasedBuySideProvisionWithCostWorker)
          Rails.logger.info("SapProvision---manage_network_buy_side_provision---ManageSellBasedBuySideProvisionWorker---")
          ManageSellBasedBuySideProvisionWithCostWorker.perform_async(lr.id, cost&.id)
        else
          Rails.logger.info("SapProvision---manage_network_buy_side_provision---DelayedJob---")
          self.send_later_with_options({queue: 'provision'}, :manage_sell_based_buy_side_provision_for, lr, cost)
        end
      end
    else
      Rails.logger.info "SAP Provision 005 else part"
      current_pd = transport_order.current_provision_detail
      Rails.logger.info "SAP Provision 006 else part #{current_pd.inspect}"
      if SapProvision.can_create_provision?(current_pd)
        Rails.logger.info "SAP Provision: TO ID #{transport_order.id} status--> #{transport_order.state} Cost Challan# #{cost.try(:id)} PD ID--> #{current_pd.try(:id)} PD status --> #{current_pd.try(:status)} Create Network Provision started --> #{Time.now}"
        SapProvision::Create.new(nil, transport_order).create_provision
      else
        Rails.logger.info "SAP Provision: TO ID #{transport_order.id} status--> #{transport_order.state} Cost Challan# #{cost.try(:id)} PD ID--> #{current_pd.try(:id)} PD status --> #{current_pd.try(:status)} Revise Network Provision started --> #{Time.now}"
        SapProvision::Revise.new(current_pd).revise_provision
      end
    end
  end

  def get_revenues_network_buy_side_provision
    Rails.logger.info "SAP Provision Inside : get_revenues_network_buy_side_provision 001"
    revenues, cost = [], nil
    if transport_order.is_a?(AttachedVehicleOrder) && transport_order.transport_orders.all?{|to| to.is_a?(Challan) && to.is_delivery_trip }
      Rails.logger.info "SAP Provision Inside get revenues 002 : transport_order #{transport_order} 002"
      transport_order.transport_orders.select{|ch| ch.active_cost_provision_detail.present? }.map(&:close_provision)
      Rails.logger.info "SAP Provision Inside get revenues 003"
      revenues = transport_order.transport_orders.map{|ch| ch.try(:requestable_for_billing_is_manifest?) ? ch.requestable_for_billing.lrs : ch.requestable_for_billing}
      Rails.logger.info "SAP Provision Inside get revenues 004 : #{revenues.inspect}"
    elsif transport_order.is_a?(Lr)
      Rails.logger.info "SAP Provision Inside get revenues 005: #{transport_order.inspect}"
      revenues = transport_order.revenue_contributers.map{|rc| rc.revenue_contributer.try(:master_lr) }.uniq.compact
      Rails.logger.info "SAP Provision Inside get revenues 006: #{revenues.inspect}"
    elsif transport_order.is_a?(AttachedVehicleOrder)
    elsif transport_order.try(:requestable_for_billing_is_manifest?) && transport_order.is_delivery_trip
      Rails.logger.info "SAP Provision Inside get revenues 007"
      revenues = transport_order.requestable_for_billing.lrs
      Rails.logger.info "SAP Provision Inside get revenues 008: #{revenues.inspect}"
    elsif transport_order.is_a?(VehicleOrder)
      Rails.logger.info "SAP Provision Inside get revenues 009"
      revenues = transport_order.revenue_contributers.map(&:revenue_contributer)
      Rails.logger.info "SAP Provision Inside get revenues 0010: #{revenues.inspect}"
    elsif transport_order.requestable.is_a?(VehicleOrder)
      Rails.logger.info "SAP Provision Inside get revenues 0011"
      revenues = (transport_order.primary_requestable.is_a?(Manifest) ? transport_order.primary_requestable.lrs : [transport_order.primary_requestable])
      Rails.logger.info "SAP Provision Inside get revenues 0012: #{revenues.inspect}"
      cost = transport_order
      Rails.logger.info "SAP Provision Inside get revenues 0013: #{cost.inspect}"
    end
    return [revenues.flatten.compact.uniq.map(&:master_lr).compact.uniq.select{|lr| can_custom_manage_revenue_based_buy_side_provision(lr, cost) }, cost]
  end
end

class SapProvision::Create
  RR_TYPE1_DT = "ZD"
  RR_TYPE2_DT = "ZF"
  CP_TYPE1_DT = "ZA"
  CP_TYPE2_DT = "ZE"
  TOPAY       = "TOPAY"
  SHIPXLR     = "SHIPXLR"
  SHIPXTRIP   = "STRIP"
  SHIPXVEH    = "VEHICLE_NO"
  NWFEADHOC   = "NWFEADHOC"
  NWLHTRIP    = "NWLHTRIP"
  NWFEDED     = "NWFEDED"

  attr_accessor :revenue_contributer, :cost_contributer, :request_for_type2

  def initialize(revenue_contributer=nil, cost_contributer=nil, request_for_type2=false)
    return if revenue_contributer.blank? && cost_contributer.blank? || (revenue_contributer.present? && !revenue_contributer.shipper.revenue_provision_required?)
    @revenue_contributer = revenue_contributer
    cc = ((cost_contributer.blank? && revenue_contributer.present?) ? SapProvision.get_cost_transport_order_for(revenue_contributer) : cost_contributer)
    @cost_contributer = cc if cc.present? && cc.can_manage_provision?(request_for_type2)
  end

  def create_provision
    Rails.logger.info "SAP Provision 08 Inside create_provision"
    provision_details_reversal_for_child
    if revenue_contributer.present?
      Rails.logger.info "SAP Provision: TO ID #{revenue_contributer.id} status--> #{revenue_contributer.state} Created MLL Provision started --> #{Time.now}"
      create_mll_provision
      ### Comment by sandeep Because of duplicate provisions
      # reconfirm_mll_cost_provision if cost_contributer.blank? #ugly way to check cost provision once again Ticket# 11987
    elsif cost_contributer.present? #Network movement
      Rails.logger.info "SAP Provision: TO ID #{revenue_contributer.try(:id)} status--> #{revenue_contributer.try(:state)} Cost Challan# #{cost_contributer.id} status--> #{cost_contributer.try(:state)} Created Network Provision started --> #{Time.now}"
      create_mll_network_provision
    end
  end

  def reconfirm_mll_cost_provision
    return unless cost_contributer.blank? && revenue_contributer.delivered?
    cc = SapProvision.get_cost_transport_order_for(revenue_contributer)
    if cc.present? && cc.provision_details.select{|pd| !SapProvision.is_type2?(pd)}.blank?
      Rails.logger.info "SAP Provision: TO ID #{cc.id} status--> #{cc.state} Created MLL Provision started Retrigger cost--> #{Time.now}"
      cc.manage_provision_offline
    end
  end

  def provision_details_reversal_for_child
    [revenue_contributer, cost_contributer].compact.select{|_to| _to.is_a?(TripOrder) || _to.is_a?(AttachedVehicleOrder)}.each do |_to|
      _to.provision_details_reversal_for_child
    end
  end

  def create_mll_provision
    Rails.logger.info "create_mll_provision line 259: : TO ID #{revenue_contributer.id}"
    active_revenue = revenue_contributer.current_provision_detail
    Rails.logger.info "SAP Provision 111 Active Revenue : #{active_revenue.inspect}"
    active_cost = active_revenue.try(:cost_provision_detail)
    Rails.logger.info "SAP Provision 12 Active Cost : #{active_cost.inspect}"
    ProvisionDetail.transaction do
      if SapProvision.can_create_provision?(active_revenue)
        Rails.logger.info "create_mll_provision line 263: : TO ID #{revenue_contributer.id}"
        if revenue_contributer&.requestable == true &&  (revenue_contributer&.requestable&.try(:line_haul?) || revenue_contributer&.requestable&.try(:pickup?))
          Rails.logger.info "SAP Provision 1221 Revenue provision Not required for first and second leg"
        else
          Rails.logger.info "SAP Provision 13"
          active_revenue = build_provision_detail_for
          Rails.logger.info "SAP Provision 11 Active Revenue : #{active_revenue.inspect}"
          if active_revenue.present?
            if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
              Rails.logger.info("SapProvision::Create---create_mll_provision---ProvisionDetailPostDataWorker---")
              ProvisionDetailPostDataWorker
                .set(queue: 'provisionpost', wait_until: 2.minutes.from_now)
                .perform_async(active_revenue.id, active_revenue.class.name)
            else
              Rails.logger.info("SapProvision::Create---create_mll_provision---DelayedJob---")
              active_revenue.send_later_with_options({queue: 'provisionpost', run_at: 2.minutes.since}, :post_data)
            end
          end
        end
      end
      Rails.logger.info "SAP Provision 12 Cost contributer : #{cost_contributer.inspect}"
      if revenue_contributer&.consignment_type != "MULTILEG"
        if cost_contributer.present? && SapProvision.can_create_provision?(active_cost)
          Rails.logger.info "SAP Provision 13 inside Cost contributer : #{cost_contributer}"

          active_cost = build_provision_detail_for(:cost)
          Rails.logger.info "SAP Provision 14 Active Cost : #{active_cost}"
        elsif cost_contributer.blank?
          Rails.logger.info "SAP Provision 15"
          ch = SapProvision.get_cost_transport_order_for(revenue_contributer)
          Rails.logger.info "SAP Provision 16 : ch #{ch.inspect}"
          if ch.present? && ch.delivered? && Delayed::Job.where(queue: "provision").where("failed_at is null AND handler like ?", '%#{ch.id}%').pluck(:id).blank?
            Rails.logger.info "SAP Provision 21 : ch #{ch.delivered?}"
            if SidekiqWorker.is_worker_active?(ChallanManageProvisionOfflineWorker)
              Rails.logger.info("SapProvision---create_mll_provision---ChallanManageProvisionOfflineWorker---")
              ChallanManageProvisionOfflineWorker.set(queue: 'provision', wait_until: 2.minutes.from_now).perform_async(ch.id, ch.class.name)
            else
              Rails.logger.info("SapProvision---create_mll_provision---DelayedJob---")
              ch.send_later_with_options({ queue: 'provision', run_at: 2.minutes.since }, :manage_provision_offline)
            end
          elsif ch.blank? && revenue_contributer.is_a?(Lr) && revenue_contributer.delivered? && revenue_contributer.delivery_event_recorded_at.present? && revenue_contributer.dispatch_event_created_at.present? && ((revenue_contributer.delivery_event_recorded_at - revenue_contributer.dispatch_event_created_at) / 1.hour).round == 0
            Rails.logger.info "SAP Provision 22 : ch #{ch.inspect}"
            ch = SapProvision.get_buy_side_linked_shipment(revenue_contributer).procurement_challans.select{|ch| ch.send(:requestable_for_billing_is_manifest?) ? ch.send(:requestable_for_billing).try(:delivery?) : true}.last
            Rails.logger.info "SAP Provision 23 : ch #{ch.inspect}"
            if ch.present? && ch.delivered?
              if SidekiqWorker.is_worker_active?(ChallanManageProvisionOfflineWorker)
                Rails.logger.info("SapProvision---create_mll_provision---ChallanManageProvisionOfflineWorker---")
                ChallanManageProvisionOfflineWorker.set(queue: 'provision', wait_until: 5.minutes.from_now).perform_async(ch.id, ch.class.name)
              else
                Rails.logger.info("SapProvision---create_mll_provision---DelayedJob---")
                ch.send_later_with_options({ queue: 'provision', run_at: 5.minutes.since }, :manage_provision_offline)
              end
            end
          end
          Rails.logger.info "SAP Provision: TO ID #{revenue_contributer.id} #{ch.try(:id)} | #{ch.try(:state)} Auto Re-Triggered Cost when RP creation--> #{ch.try(:can_manage_provision?)}"
        end
        active_revenue = revenue_contributer.current_provision_detail if active_revenue.blank?
        Rails.logger.info "SAP Provision: TO ID #{revenue_contributer.id} (#{revenue_contributer.transport_order_reference}) status--> #{revenue_contributer.state} --> [Revenue:- #{active_revenue.id}, Cost:- #{active_cost.try(:id)}] --> #{Time.now}"
        if active_cost.present?
          active_revenue.update_attributes({linked_detail_id: active_cost.id})
          active_cost.update_attributes({linked_detail_id: active_revenue.id})          
          # unless active_revenue.created? ## Commented
            if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
              Rails.logger.info("SapProvision::Create---create_mll_provision---ProvisionDetailPostDataWorker---")
              ProvisionDetailPostDataWorker
                .set(queue: 'provisionpost')
                .perform_at(2.minutes.from_now, active_cost.id, active_cost.class.name)
            else
              Rails.logger.info("SapProvision::Create---create_mll_provision---DelayedJob---")
              active_cost.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
            end
          # end
        end
      end
    end
  end

  def create_mll_network_provision
    if get_ref1(:cost).blank? || get_ref2.blank?
      Rails.logger.info "SAP Provision: TO ID #{cost_contributer.id} (#{cost_contributer.transport_order_reference}) BA name #{cost_contributer.service_provider_name} --> #{Time.now}"
      # if cost_contributer&.requestable&.procurement_type == "MULTILEG"
      #   Rails.logger.info "SAP Provision create_mll_network_provision 001"
      #   cost = build_provision_detail_for(:cost)
      #   Rails.logger.info "SAP Provision create_mll_network_provision 002 #{cost.inspect}"
      #   if cost.present?
      #     Rails.logger.info "SAP Provision :: inside create_mll_network_provision :: SAP Provision: TO ID #{cost_contributer.id} (#{cost_contributer.transport_order_reference}) PD #{cost.try(:id)} status #{cost.try(:status)} --> #{Time.now}"
      #     cost.send_later_with_options({queue: 'provision'}, :post_data)
      #   end
      # end
    else
      Rails.logger.info "SAP Provision else part 01"
      cost = build_provision_detail_for(:cost)
      Rails.logger.info "SAP Provision #{cost.inspect}"
      if cost.present?
        Rails.logger.info "SAP Provision: TO ID #{cost_contributer.id} (#{cost_contributer.transport_order_reference}) PD #{cost.try(:id)} status #{cost.try(:status)} --> #{Time.now}"
        if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
          Rails.logger.info("SapProvision::Create---create_mll_network_provision---ProvisionDetailPostDataWorker---")
          ProvisionDetailPostDataWorker.set(queue: 'provisionpost').perform_at(2.minutes.from_now, cost.id, cost.class.name)
        else
          Rails.logger.info("SapProvision::Create---create_mll_network_provision---DelayedJob---")
          cost.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
        end
      end
    end
  end

  def build_provision_detail_for(type=:revenue)
    if type == :cost && cost_contributer.can_manage_provision?(request_for_type2)
      cost = CostProvisionDetail.create(transport_order_id: cost_contributer.id, status: ProvisionDetail::CREATED, ref2: get_ref2, ref1: get_ref1(:cost), transaction_date: cost_contributer.get_provision_transaction_date, provision_date: get_provision_date(cost_contributer))
      if cost.present?
        Rails.logger.info "SAP Provision: TO ID #{cost_contributer.id} (#{cost_contributer.transport_order_reference}) --> Cost:- #{cost.id} Created Cost provision #{Time.now}"
        return cost
      else
        raise ShipxException.new("SAP Provision: Unable to create cost provision for #{cost_contributer.id} (#{cost_contributer.number})", self)
      end
    elsif type == :revenue && revenue_contributer.can_manage_provision?(request_for_type2)
      revenue = RevenueProvisionDetail.create(transport_order_id: revenue_contributer.id, status: ProvisionDetail::CREATED, ref2: get_ref2, ref1: get_ref1, transaction_date: revenue_contributer.get_provision_transaction_date, provision_date: get_provision_date(revenue_contributer))
      if revenue.present?
        Rails.logger.info "SAP Provision: TO ID #{revenue_contributer.id} (#{revenue_contributer.transport_order_reference}) --> Revenue:- #{revenue.id} Created Revenue provision #{Time.now}"
        return revenue
      else
        raise ShipxException.new("SAP Provision: Unable to create revenue provision for #{revenue_contributer.id} (#{revenue_contributer.number})", self)
      end
    end
  end

  def get_ref1(type=:revenue)
    Rails.logger.info "SAP Provision get_ref1 001#{type}"
    if type == :cost
      Rails.logger.info "SAP Provision get_ref1 002"
      (is_type2? ? CP_TYPE2_DT : CP_TYPE1_DT)
    else
      (is_type2? ? RR_TYPE2_DT : RR_TYPE1_DT)
    end
  end

  def get_ref2
    Rails.logger.info "SAP Provision get_ref2 001"
    return @ref2 if @ref2.present?
    Rails.logger.info "SAP Provision get_ref2 after present 002"
    @ref2 = if revenue_contributer.blank?
      Rails.logger.info "SAP Provision get_ref2 003 #{@ref2.inspect}"
      return NWFEDED if cost_contributer.is_a?(AttachedVehicleOrder)
      Rails.logger.info "SAPProvision get_ref2 004"
      consignment_type = cost_contributer&.requestable.lrs.map{|i| i&.transport_order_extension.try(:consignment_type)}
      return NWFEADHOC if consignment_type.present? && consignment_type.include?("MULTILEG")
      Rails.logger.info "SAPProvision get_ref2 0044"
      return nil if !cost_contributer.try(:requestable_for_billing_is_manifest?) || cost_contributer.is_delivery_trip
      Rails.logger.info "SAP Provision get_ref2 005 "
      (cost_contributer.is_line_haul_trip || cost_contributer.is_feeder_trip) ? NWLHTRIP : NWFEADHOC
      Rails.logger.info "SAP Provision get_ref2 006 #{cost_contributer.inspect}"
    else
      Rails.logger.info "SAP Provision get_ref2 007"
      case revenue_contributer.type
        when "AttachedVehicleOrder" then SHIPXVEH
        when "TripOrder" then SHIPXTRIP
        when "Lr" then (revenue_contributer.is_master_to_pay? ? TOPAY : SHIPXLR)
      end
    end
  end

  def get_provision_date(shipment)
    return Date.today
    return nil if shipment.contract.blank?
    if shipment.contract.try(:when_to_provision) == Contract::WHEN_TO_PROVISION_OPTION_DISPATCHED
      created_at = shipment.events.detect { |e| e.event_type == Event::DISPATCHED }.try(:created_at)
      SapProvisionMaster.new.compare_and_get_date(shipment.dispatch_date, created_at)
    elsif shipment.contract.try(:when_to_provision) == Contract::WHEN_TO_PROVISION_OPTION_DELIVERED
      if shipment.get_provision_transaction_date.blank?
        SapProvisionMaster.new.compare_and_get_date(shipment.original_eta, Date.today)
      else
        created_at = shipment.events.detect { |e| e.event_type == Event::DELIVERED }.try(:created_at)
        SapProvisionMaster.new.compare_and_get_date(shipment.delivered_at, created_at)
      end
    end
  end

  def is_type2?
    Rails.logger.info "SAP Provision 550 : request_for_type2 : #{request_for_type2.inspect}"
    return false unless request_for_type2
    return false if revenue_contributer.blank?
    revenue_contributer.get_provision_transaction_date.blank? && (revenue_contributer.provision_details.blank? || revenue_contributer.current_provision_detail&.ref1 == RR_TYPE2_DT)
  end
end

class SapProvision::Revise

  attr_accessor :current_pd

  def initialize(current_pd)
    @current_pd = current_pd
  end

  def revise_provision
    Rails.logger.info "SAP Provision: Revise Current Provision started #{current_pd.try(:transport_order_id)} PD #{current_pd.try(:id)}--> #{current_pd.try(:status)}"
    return if current_pd.blank? || current_pd.created?
    if current_pd.submitted? || current_pd.revise_failed?
      Rails.logger.info "SAP Provision 0008 : current_pd #{current_pd.inspect}"
      if SapProvisionMaster.new.get_changes(current_pd).values.compact.present?
        Rails.logger.info "SAP Provision 0009 : current_pd #{current_pd.inspect}"
        current_pd.update_attributes(status: ProvisionDetail::REQUEST_FOR_REVISE)
        if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
          Rails.logger.info("SapProvision::Revise---revise_provision---ProvisionDetailPostDataWorker---")
          ProvisionDetailPostDataWorker
            .set(queue: 'provisionpost')
            .perform_at(2.minutes.from_now, current_pd.id, current_pd.class.name)
        else
          Rails.logger.info("SapProvision::Revise---revise_provision---DelayedJob---")
          current_pd.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
        end
           #### For Revise ZA
        if current_pd&.is_revenue?
          Rails.logger.info "SAP Provision: Inside Revise ZA: #{current_pd&.inspect}"
          if current_pd&.cost_provision_detail.present?
            cost_transport_order = current_pd&.cost_provision_detail&.transport_order
            Rails.logger.info "SAP Provision: Inside Revise ZA Call: #{cost_transport_order&.inspect}"
            cost_transport_order.manage_provision_offline if cost_transport_order.respond_to?(:manage_provision_offline)
          end
        end
      else
        Rails.logger.info "SAP Provision: Revise fields are same value so skipped for #{current_pd.id}"
      end
    elsif current_pd.submit_failed? || (current_pd.closed? && current_pd.transport_order.try(:invoice).try(:prepared?) && current_pd.transport_order.try(:invoice).try(:revision_count).to_i > 0)
      current_pd.update_attributes(status: ProvisionDetail::IN_PROGRESS)
      Rails.logger.info "SAP Provision 0011"
      if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
        Rails.logger.info("SapProvision::Revise---revise_provision---ProvisionDetailPostDataWorker---")
        ProvisionDetailPostDataWorker
          .set(queue: 'provisionpost')
          .perform_at(2.minutes.from_now, current_pd.id, current_pd.class.name)
      else
        Rails.logger.info("SapProvision::Revise---revise_provision---DelayedJob---")
        current_pd.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
      end
    elsif !current_pd.completed?
      Rails.logger.info "SAP Provision: Revise Exception case old not completed #{current_pd.id}--> #{current_pd.status}"
      current_pd.generate_provision_detail_event!({description: "Auto Retrigger"})
      if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
        Rails.logger.info("SapProvision::Revise---revise_provision---ProvisionDetailPostDataWorker---")
        ProvisionDetailPostDataWorker
          .set(queue: 'provisionpost')
          .perform_at(2.minutes.from_now, current_pd.id, current_pd.class.name)
      else
        Rails.logger.info("SapProvision::Revise---revise_provision---DelayedJob---")
        current_pd.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
      end
    end
  end

end

class SapProvision::Close

  attr_accessor :current_pd

  def initialize(current_pd)
    @current_pd = current_pd
  end

  def close_provision
    return if current_pd.request_for_close?
    ProvisionDetail.transaction do
      if current_pd.transport_order.provision_details.size == 1 && current_pd.created?
        Rails.logger.info "SAP Provision: Close Only one Provision and created so destroyed for Transport Order Id #{current_pd.transport_order_id}"
        current_pd.destroy
        linked_pd = [current_pd.respond_to?(:cost_provision_detail) ? current_pd.cost_provision_detail : current_pd.revenue_provision_detail]
        !linked_pd.submitted? ? linked_pd.destroy : linked_pd.update_attributes(linked_detail_id: nil)
      elsif current_pd.submitted?
        Rails.logger.info "SAP Provision: Close Requested #{current_pd.id}--> #{current_pd.status}"
	cost = current_pd.is_a?(ProvisionDetail) && current_pd.is_cost? ? current_pd : current_pd.cost_provision_detail
        cost.update_attributes(status: ProvisionDetail::REQUEST_FOR_CLOSE) if cost.present?
        current_pd.update_attributes(status: ProvisionDetail::REQUEST_FOR_CLOSE)
        if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
          Rails.logger.info("SapProvision::Close---close_provision---ProvisionDetailPostDataWorker---")
          ProvisionDetailPostDataWorker
            .set(queue: 'provisionpost')
            .perform_at(2.minutes.from_now, current_pd.id, current_pd.class.name)
        else
          Rails.logger.info("SapProvision::Close---close_provision---DelayedJob---")
          current_pd.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
        end
      end
      Rails.logger.info "SAP Provision: Close Completed #{current_pd.transport_order.id} --> #{current_pd.transport_order.status}"
    end
  end
end
