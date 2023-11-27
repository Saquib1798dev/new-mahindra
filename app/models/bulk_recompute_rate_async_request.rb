class BulkRecomputeRateAsyncRequest

  def initialize(request, current_user)
    @request = request
    @current_user = current_user
  end

  def bulk_recompute_rate(criteria)
    begin
      @request.update_attributes!(status: AsyncRequest::STATUS_PROCESSING)
      params = ActiveSupport::JSON.decode(criteria)
      company = @current_user.company

      to_ids = get_to_ids(params, company)

      if to_ids.count > 6000
         @request.update_attributes!(remarks: "Number of TransportOrders is more (#{to_ids.size}), Please try changing the criteria", 
                                     status: AsyncRequest::STATUS_COMPLETED )
      elsif to_ids.present?
         bulk_recompute_rate_for(to_ids)
      else
         @request.update_attributes!(remarks: "No TransportOrders found for the given criteria", 
                                     status: AsyncRequest::STATUS_COMPLETED )
      end
    rescue Exception => e
      Rails.logger.info("Bulk recompute in browser: #{e.message}")
      @request.update_attributes!(:remarks => "Error in Recomputing", :status => AsyncRequest::STATUS_COMPLETED)
      false
    end
  end

  def get_to_ids(params, company)
    contract_type = params["contract_type"]
    contract_ids = []
    to_ids = []
    start_date, end_date = 3.months.ago.beginning_of_day, Time.current.end_of_day

    if params['start_date'].present? && params['end_date'].present?
      start_date = params['start_date']
      start_date = Time.zone.parse(start_date.to_s) unless start_date.is_a?(Time)
      start_date = start_date.beginning_of_day
      end_date = params['end_date']
      end_date = Time.zone.parse(end_date.to_s) unless end_date.is_a?(Time)
      end_date = end_date.end_of_day
    end

    if params["contract_id"].present?
      contract_ids = [params["contract_id"].to_i]
    else
      contract_ids = contract_type == "VENDOR" ? company.fetch_vendor_contract_list_for_bulk_recompute(params["cus_or_ven_id"]) :
                                                    company.fetch_customer_contract_list_for_bulk_recompute(params["cus_or_ven_id"])
    end

    while(start_date < end_date)
       from_date = start_date
       to_date = [end_date, start_date + 15.days].min
       to_ids += get_to_ids_for_date_range(company, contract_type, contract_ids, from_date, to_date)
       start_date = to_date
    end

    to_ids.compact.uniq
  end

  def get_to_ids_for_date_range(company, contract_type, contract_ids, from_date, to_date)
    query = contract_type == "VENDOR" ? TransportOrder.where(shipper_id: company.id) : 
                                          TransportOrder.where(service_provider_id: company.id)

    query = query.where("created_at >= ? AND created_at <= ?", from_date, to_date)
    query = query.where(contract_id: contract_ids) if contract_ids.present?

    query     = query.where("state NOT IN (?)", TransportOrder::EXCLUDE_STATUS_LIST_FOR_BULK_RECOMPUTE)
    query    = query.where("invoice_id is null OR exists (select '1' from invoices where id = transport_orders.invoice_id AND status != 'submitted')")
    query.pluck(:id)
  end

  def bulk_recompute_rate_for(to_ids)
    lrs, trips, avos, ssos, challans, vos = 0, 0, 0, 0, 0, 0

    to_ids.each_slice(400) do |batch|
      batch_to_ids = TransportOrder.where(id: batch)
      
      batch_to_ids.each do |to_id|
        to = TransportOrder.find_by_id(to_id)

        case to.type
        when "Lr"
          lrs = lrs + 1
        when "TripOrder"
          trips = trips + 1
        when "AttachedVehicleOrder"
          avos = avos + 1
        when "Challan"
          challans = challans + 1
        when "VehicleOrder"
          vos = vos + 1
        when "SuppServiceOrderBill"
          ssos = ssos + 1
        end
        begin
          TransportOrder.transaction(requires_new: true) do
            to.compute_rate_and_save
          end
        rescue => e
          Rails.logger.warn("Bulk recompute failed for #{@request.id} TransportOrder #:- #{to.id}")
        end
      end
    end

    total_tos = "LRs: #{lrs}, TripOrders: #{trips}, AVOs: #{avos}, SSOs: #{ssos}, VOs: #{vos}, Challans: #{challans}"
    @request.update_attributes!(:remarks => " Recomputed - #{total_tos} ", :status => AsyncRequest::STATUS_COMPLETED)
  end
end
