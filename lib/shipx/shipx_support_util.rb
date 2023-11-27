module ShipxSupportUtil 

  def find_object(obj_detail, obj_class, othr_attr = nil)
    objs = othr_attr.present? ? obj_class.constantize.send("find_all_by_#{othr_attr}", obj_detail)
                              : obj_detail.is_a?(Integer) ? obj_class.constantize.find_all_by_id(obj_detail) 
                                                          : obj_class.constantize.find_all_by_name(obj_detail)
    objs = objs.reject(&:canceled?) if obj_class == "Lr"
    objs.count == 1 ? obj = objs.first : @error = "#{objs.count} #{obj_class.pluralize} found"
    return obj
  end

  def change_pkg(lr_num, no_of_units, desc = nil)
    lr = find_object(lr_num, "Lr", "number")
    return @error unless lr

    lrcs = lr.lr_contents

    flag = desc.present? ? change_single_lrc_pkg(lr, no_of_units, desc) 
                         : lrcs.count > 1 ? change_multi_lrc_pkg(lr, no_of_units) 
                                          : change_single_lrc_pkg(lr, no_of_units, nil)

    flag ? [lr.send(:set_number_of_pieces), lr.save!] : [@error, lr_num]
  end

  def change_single_lrc_pkg(lr, no_of_units, desc)
    lrc = desc.present? ? lr.lr_contents.where(product_name: desc.to_s).first : lr.lr_contents.first
    if lrc.nil?
      @error = "No Matching product found" 
      return false
    end

    lrc.update_attributes!(units: no_of_units.to_i)
  end

  def change_multi_lrc_pkg(lr, no_of_units)
    @error = "Multiple LRcontent - select one to be modified"
    return false
    #TBD
  end

  def change_wt(lr_num, wt, vwt)
    lr = find_object(lr_num, "Lr", "number")
    return @error unless lr

    lr.update_attributes!(weight: wt.to_f, volumetric_weight_input: vwt.to_f)
  end

  def change_lane(m, new_lane_name, old_lane_name, new_lane_id = nil, old_lane_id = nil)
    new_lane = new_lane_id.present? ? find_object(new_lane_id, "Lane") : find_object(new_lane_name, "Lane", "name")
    old_lane = old_lane_id.present? ? find_object(old_lane_id, "Lane") : find_object(old_lane_name, "Lane", "name")
    return @error if @error

    m.update_attributes!(lane_id: new_lane.id)
    redetermine_org_and_dest(m)
    true
  end

  def redetermine_org_and_dest(m)
    origin_id, dest_id = m.determine_origin_and_destination

    assocs = [m.challan] + [m.trip_order]
    assocs.flatten.compact.uniq.each do |_to|
      _to.update_attributes!(consignor_address_id: origin_id, consignee_address_id: dest_id)
      _to.update_attributes!(serving_facility_at_origin_id: m.lane.origin_facility_id, serving_facility_at_destination_id: m.lane.destination_facility_id) if _to.is_a?(TripOrder)
    end
  end

  def switch_all_trips_to_new_lane(old_lane_id, new_lane_id)
    old_lane = find_object(old_lane_id, "Lane")
    new_lane = find_object(new_lane_id, "Lane")
    return @error if @error

    ml = Manifest.where(lane_id: old_lane_id)
    ml.map{|m| change_lane(m, new_lane.name, new_lane_id, old_lane.name, old_lane_id)}
  end

   def change_vehicle(obj_number, new_vehicle_number, old_vehicle_number=nil, type="Lr")
    obj = find_object(obj_number, type, "number")

    return @error unless obj
    return "Error: #{obj_number} is not an Lr/Trip" unless obj.is_a?(Lr) || obj.is_a?(Manifest)
    return "Error: Blank Vehicle_number" if new_vehicle_number.blank?
  
    old_v = obj.challan.try(:vehicle)
    new_v = find_object(Vehicle.sanitize(new_vehicle_number), "Vehicle", "registration_number")
    old_vehicle_number = Vehicle.sanitize(old_vehicle_number) if old_vehicle_number.present?

    return "Error: Attached vehicle or blank vehicle" if old_v.blank? || [obj.challan.attached_vehicle_id, obj.challan.attached_vehicle_order_id].compact.present?
    return "Error: New vehicle not found for #{obj_number} #{new_vehicle_number}" if new_v.blank?
    return "Error: Old vehicle mismatch for #{obj_number} Given: #{old_vehicle_number} Actual: #{old_v.try(:registration_number)}" if old_vehicle_number.present? && old_v.registration_number != old_vehicle_number
    
    Manifest.transaction do
      obj.challan.update_attributes!(vehicle_id: new_v.id)
      case obj
      when Manifest then obj.update_attributes!(vehicle_number: new_v.registration_number) 
      when Lr then obj.update_attributes!(vehicle_id: new_v.id)
      end
      true
    end
  end

#delay job scripts
  def active_jobs
    @aj = Delayed::Job.where(failed_at: nil).where('locked_by is not null').all
    puts "\nActive Jobs: #{@aj.count} \n"
    @aj.each do |j|
      method = $1 if j.handler.match(/args:\n- (:[^\n]*)/m)
      object = $1.to_s.gsub(/^.*(object:|class )/, '') if j.handler.match(/\nobject: ([^\n]*)/m)
      puts "\n #{j.id} - #{j.locked_by} - #{j.run_at}- #{object}##{ method}:  #{(j.locked_at - j.run_at).round(1)}:  #{(Time.now-j.locked_at).round(1)}"
    end
    return @aj.count
  end

  def task_count(n=0, handler= "delete_and_recompute_charges", sp_id=nil)
    handler = "service_provider_id: #{sp_id}%"+handler unless sp_id.nil?
    d_jobs = Delayed::Job.where(failed_at: nil, last_error: nil, locked_by: nil).where('run_at < ?', Time.now + n.minutes).where('handler like ?', '%'+"#{handler}"+'%')
      puts "Count: #{d_jobs.count}"
      return d_jobs.count
  end

  def errors_count(fetch_last_job=false)
    errored_jobs = Delayed::Job.where(failed_at: nil, locked_at: nil).where('last_error is not null').all
    errored_jobs.map(&:last_error).map{|x| puts "----- #{x[0..100]}"}
    @last_error_job = errored_jobs.last if fetch_last_job
    return "Errors count: #{errored_jobs.count}"
  end

  def get_last_job(end_v=1000)
    errors_count(true) if @last_error_job.nil?
    puts "#{@last_error_job.handler[0..end_v]}"
  end

  def get_last_job_error(end_v=1000)
    errors_count(true) if @last_error_job.nil?
    puts "#{@last_error_job.last_error[1..end_v]}}"
  end
end
