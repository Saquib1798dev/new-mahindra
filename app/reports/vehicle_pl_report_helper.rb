module VehiclePlReportHelper
  def attached_vehicle_orders
	    query = AttachedVehicleOrder.where(shipper_id: @current_company.id).includes(:transport_order_extension)
	    query = query.where(vehicle_id: vehicle_id) if vehicle_id.present?
	    query = query.where("vehicle_arrived_at BETWEEN ? AND ?", @start_date.beginning_of_day, @end_date.end_of_day)
	    query.all
  end

  def challans(type='unattached')
    query = Challan.where(shipper_id: @current_company.id).includes(:transport_order_extension)
    query = vehicle_id.present? ? query.where(vehicle_id: vehicle_id) : query.where("vehicle_id is not null")
    query = query.where("dispatch_date BETWEEN ? AND ?", @start_date.beginning_of_day, @end_date.end_of_day)
    if type == 'unattached'
      query = query.where("attached_vehicle_id is null")
    elsif type == 'attached'
      query = query.where("attached_vehicle_id is not null").where(attached_vehicle_order_id: nil)
    else
      query = query.where(attached_vehicle_order_id: nil)
    end
    query.all
  end

  def vehicle_id
    @vehicle_id ||= Vehicle.find_by_registration_number(@vehicle_number) if @vehicle_number.present?
  end
  def find_percentage(price,cost)
    return 0 if price == 0
    percentage = "#{(((price-cost)/price)*100).to_f.round(2)} %"
  end

  def get_expenses(order)
    total_expenses =  order.revenue_contributers.map{|cc| (cc.cost_contributer.try(:total_charge).to_f*cc.cost_percentage)/100}.sum.to_f.round(2)
    return total_expenses
  end

  def get_total_weight(order)
    total_weight = 0
    if order.is_a?(AttachedVehicleOrder)
      total_weight = order.transport_orders.map{|ch| get_total_weight(ch)}.compact.sum.to_f.round(2)
    elsif order.is_a?(Challan)
      total_weight =  order.revenue_contributers.map(&:revenue_contributer).flatten.compact.uniq.map(&:weight_in_tonnes).sum.to_f.round(2)
    end
    return total_weight
  end

  def get_total_chargable_weight(order)
    total_weight = 0
    if order.is_a?(AttachedVehicleOrder)
      total_weight = order.transport_orders.map{|ch| get_total_chargable_weight(ch)}.compact.sum.to_f.round(2)
    elsif order.is_a?(Challan)
      total_weight =  order.revenue_contributers.map(&:revenue_contributer).flatten.compact.uniq.map(&:actual_chargeable_weight_in_tonnes).sum.to_f.round(2)
    end
    return total_weight
  end

  def get_revenues(order)
    order.map{|ch| ch.revenue_contributers.map(&:revenue_contributer)}.flatten.uniq.compact.map(&:total_charge).compact.sum.to_f.round(2)
  end

  def get_balance_receiveble(order)
    balance_receivable =  order.map{|ch| ch.revenue_contributers.map(&:revenue_contributer)}.flatten.uniq.map(&:total_balance_payable).sum.to_f.round(2)
      return balance_receivable
  end

  def get_total_expenses_sell_price(order)
      total_expenses =  order.try(:total_charge).to_f
      total_sell_price = order.revenue_contributers.map{|re| re.revenue_contributer.try(:total_charge).to_f}.sum.to_f.round(2)
    return total_expenses,total_sell_price
  end


  def get_balance_payable_receivable(order)
      balance_payable =  order.try(:total_balance_payable).to_f
      balance_receivable = order.revenue_contributers.map{|re| re.revenue_contributer.try(:total_balance_payable).to_f}.sum.to_f.round(2)
    return balance_payable,balance_receivable
  end

end
