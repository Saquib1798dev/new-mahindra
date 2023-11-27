class Integration::VehiclesController < Integration::IntegrationsController
  #ssl_required  :create
  before_filter :authenticate_api_user
  before_filter :only => [:plan] {|c| c.api_authorize_filter(:execute_vehicle_plan_api) }
  VALID_TRUCK_ATTRIBUTES = [:name, :max_weight, :max_volume, :max_length, :max_width, :max_height]
  attr_accessor :truck_categories, :bias

  def plan
    creator_company = @current_user.employed_by
    vehicles_param = params["vehicles"]
    raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00042") if vehicles_param[:weight].blank? && vehicles_param[:volume].blank?
    weight_in_tonnes = TranstechHelper.convert_weight(vehicles_param[:weight_uom].presence || "Tonnes", vehicles_param[:weight].to_f, "Tonnes")
    volume_in_cft = TranstechHelper.convert_volume((vehicles_param[:volume_uom].presence || "cft").downcase, vehicles_param[:volume].to_f, "cft", creator_company&.shipx_customer&.use_acft)
    raise APIError.new(message: "Weight/Volume limit exceeded. (Max weight: 1000Tonnes, Max Volume: 40000CFT)", status: APIError::RecordInvalid, code: "API00042") if weight_in_tonnes > 1000 || volume_in_cft > 40000
    @truck_categories = creator_company.truck_categories.map(&:truck_category)
    @truck_categories ||= creator_company.shipx_customer.truck_categories.map(&:truck_category)
    @bias = vehicles_param[:bias] == "volume" ? :max_volume : :max_weight
    count = check_exceeding_limit(weight_in_tonnes, volume_in_cft, true)
    raise APIError.new(message: "Number of Trucks required is more than 100", status: APIError::RecordInvalid, code: "API00042") if count > 100
    suggestions = matching_truck_options(weight_in_tonnes, volume_in_cft).uniq
    if suggestions.present?
      plan_response(suggestions)
    else
      raise ActiveRecord::RecordNotFound, "Valid Truck is not found or input is invalid!"
    end
  end

  private

  def matching_truck_options(target_weight, target_volume, partial=[], options=[])
    sum_of_weight = partial.present? ? partial.sum(&:max_weight) : 0
    sum_of_volume = partial.present? ? partial.sum(&:max_volume) : 0
    # check if the partial sum is equals or greater to target
    partial, sum_of_weight, sum_of_volume = check_exceeding_limit(target_weight, target_volume) if partial.blank?
    if sum_of_weight >= target_weight && sum_of_volume >= target_volume
      key_name = bias == :max_weight ? sum_of_weight : sum_of_volume
      options = options.push({key_name.to_f => partial})
      partial = []
      sum_of_weight, sum_of_volume = 0
    end
    return options if options.size > 1  # we will take only 2 best options
    partial, sum_of_weight, sum_of_volume = check_exceeding_limit(target_weight, target_volume) if partial.blank?
    r_weight = partial.present? ? (target_weight > sum_of_weight ? (target_weight - sum_of_weight) : 0) : target_weight
    r_volume = partial.present? ? (target_volume > sum_of_volume ? (target_volume - sum_of_volume) : 0) : target_volume
    _bias = :max_volume if bias == :max_weight && r_weight == 0 && r_volume.to_f > 0
    _bias = :max_weight if bias == :max_volume && r_volume == 0 && r_weight.to_f > 0 
    _bias ||= bias
    trucks = truck_categories.select {|t| t.max_weight.to_f >= r_weight.to_f && t.max_volume.to_f >= r_volume.to_f } if options.blank? || target_weight != r_weight || target_volume != r_volume
    if trucks.present?
      tr = trucks.min_by(&_bias)
    else
      trucks = truck_categories.select{|t| (target_weight.zero? || t.max_weight.to_f < target_weight.to_f) && (target_volume.zero? || t.max_volume.to_f < target_volume.to_f)}
      tr = trucks.max_by(&_bias)
    end
    if tr.present?
      partial += [tr]
    else
      return options
    end
    matching_truck_options(target_weight, target_volume, partial, options)
  end

  def check_exceeding_limit(target_weight, target_volume, get_count=false)
    partial = []
    count = 0
    max_weight_truck = truck_categories.max_by(&:max_weight)
    if max_weight_truck.max_weight < target_weight
      n = (target_weight / max_weight_truck.max_weight).to_i
      if get_count
        count += n
      elsif n > 0
        partial = partial + Array.new(n, max_weight_truck)
      end
    end
    max_volume_truck = truck_categories.max_by(&:max_volume)
    r_volume = partial.present? ? (target_volume - partial.sum(&:max_volume)) : target_volume
    if max_volume_truck.max_volume < r_volume
      n = (r_volume / max_volume_truck.max_volume).to_i
      if get_count
        count += n
      elsif n > 0
        partial += Array.new(n, max_volume_truck)
      end
    end
    sum_of_weight = partial.present? ? partial.sum(&:max_weight) : 0
    sum_of_volume = partial.present? ? partial.sum(&:max_volume) : 0
    if get_count
      count
    else
      [partial, sum_of_weight, sum_of_volume]
    end
  end

  def truck_attrs(trucks)
    _truck_attrs = []
    trucks.group_by(&:name).each do |name, list|
      _truck_attrs.push list.first.attributes.keep_if{|k, _| VALID_TRUCK_ATTRIBUTES.map(&:to_s).include?(k) }.merge(count: list.count, weight_uom: "Tonnes", volume_uom: "cft")
    end
    _truck_attrs
  end

  def plan_response(suggestions)
    suggested_trucks = suggestions.min_by{|l| [l.keys.first, l.values.count]}.values.flatten
    suggested_trucks_attrs = truck_attrs(suggested_trucks)
    _hash = {options: 
                    {
                      suggested_options: {vehicle_types: suggested_trucks_attrs}
                    }
            }
            
    root = :options
    respond_to do |format|
      format.xml { render xml: _hash[root].to_xml(root: root) }
      format.json { render json: _hash.to_json }
    end    
  end

end
