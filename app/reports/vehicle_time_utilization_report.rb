require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'

class VehicleTimeUtilizationReport

  attr_accessor   *VehicleTimeUtilizationReportForm::ATTRIBUTES
  attr_reader     :record_array, :ordered_keys, :selected_columns

  VEHICLE_NUMBER        = 'vehicle_number'
  DATE                  = 'date'
  NO_OF_RAN_HOURS       = 'no_of_ran_hours'
  NO_OF_IDLE_HOURS      = 'no_of_idle_hours'
  RAN_HOURS_PER         = 'percentage_of_ran_hours'
  IDLE_HOURS_PER        = 'percentage_of_idle_hours'

  REPORT_ATTRIBUTES             = [VEHICLE_NUMBER, NO_OF_RAN_HOURS, NO_OF_IDLE_HOURS]
  ALL_ATTRIBUTES                = [VEHICLE_NUMBER, DATE, NO_OF_RAN_HOURS, NO_OF_IDLE_HOURS, RAN_HOURS_PER, IDLE_HOURS_PER]
  HOUR_MIN_ATTRIBUTES           = [NO_OF_RAN_HOURS, NO_OF_IDLE_HOURS]

  TOTALABLE_ATTRIBUTES          = [NO_OF_RAN_HOURS, NO_OF_IDLE_HOURS]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    selected_columns.select! { |x| x.strip.length > 0 }
    @selected_columns = ([DATE] + selected_columns).uniq if @summary_by == VehicleTimeUtilizationReportForm::DETAILS
    @ordered_keys = ALL_ATTRIBUTES

    @current_company = user.employed_by

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @date_difference = ((@end_date_plus_one.to_date > Date.today ? Date.today + 1.day : @end_date_plus_one.to_date) - @start_date.to_date).to_i

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report
    @record_array = []

    query = Challan.eager_load(:vehicle).where("((? Between dispatch_date and delivered_at) or (? Between dispatch_date and delivered_at) or (dispatch_date Between ? and ?) or (delivered_at Between ? and ?))", @start_date, @end_date_plus_one, @start_date, @end_date_plus_one, @start_date, @end_date_plus_one)

    query = query.where(shipper_id: @current_company.id)
    query = query.where(state: Lr::DELIVERED)

    if @vehicle_number.present?
      query = query.where("vehicles.registration_number = ?", @vehicle_number)
    end

    if @service_provider_id.present?
      query = query.where(service_provider_id: @service_provider_id)
    end

    @ch_lists = query.order("vehicles.registration_number").group_by(&:vehicle_number)

    total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=") }
    end

    @ch_lists.each do |k ,v|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      record_obj[VEHICLE_NUMBER]    = k
      if @summary_by == VehicleTimeUtilizationReportForm::SUMMARY

        date_second_difference        = @date_difference*24*60*60
        ran_second_difference         = @date_difference.times.map{|dd| v.map { |ch| find_second_diff((@start_date + dd.days), ch.dispatch_date, ch.delivered_at).abs}.sum}.sum
        idle_second_difference        = (@include_day == 'true') ?
                                          (date_second_difference - (ran_second_difference)- 86400):
                                          (date_second_difference - (ran_second_difference))

        record_obj[NO_OF_RAN_HOURS]   = ran_second_difference
        record_obj[NO_OF_IDLE_HOURS]  = idle_second_difference
        record_obj[RAN_HOURS_PER]     = percentage_for(date_second_difference,ran_second_difference)
        record_obj[IDLE_HOURS_PER]    = percentage_for(date_second_difference,idle_second_difference)

        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)

        if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += @record_array.last[totalable_column].to_f if total_record_obj.respond_to?("#{totalable_column}=") }
        end
      else
        @date_difference.times do |diff|
          diff_date = (@start_date + diff.days)

          record_obj[DATE]              = get_date(diff_date)

          ran_second_difference         = v.map { |ch| find_second_diff(diff_date, ch.dispatch_date, ch.delivered_at).abs}.sum
          idle_second_difference        = (get_time_diff(ran_second_difference).include?("24:00")) ? 0 : (86400 - ran_second_difference)

          record_obj[NO_OF_RAN_HOURS]   = ran_second_difference
          record_obj[NO_OF_IDLE_HOURS]  = idle_second_difference
          record_obj[RAN_HOURS_PER]     = percentage_for(86400, ran_second_difference)
          record_obj[IDLE_HOURS_PER]    = percentage_for(86400, idle_second_difference)

          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)

          if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += @record_array.last[totalable_column].to_f if total_record_obj.respond_to?("#{totalable_column}=") }
          end
        end
      end
    end

    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.select! { |x| x.strip.length > 0 }
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = display_total_hour_and_min(total_record_obj[totalable_column])} if totalable_columns.include?(NO_OF_RAN_HOURS) || totalable_columns.include?(NO_OF_IDLE_HOURS)
      add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, selected_columns)
    end
    get_record_array if @report_format != HTML_FORMAT
  end

  def get_time_diff(diff_seconds)
    if diff_seconds != 0 && @include_day == 'true' && @summary_by == VehicleTimeUtilizationReportForm::DETAILS
      "24:00 ( #{day_conversion(diff_seconds).ceil} #{pluralize_string('Day',day_conversion(diff_seconds).ceil)})"
    elsif diff_seconds != 0 && @include_day == 'true' && @summary_by == VehicleTimeUtilizationReportForm::SUMMARY
      "#{sprintf '%02d',((day_conversion(diff_seconds).ceil)*24).to_i} Hours ( #{day_conversion(diff_seconds).ceil} #{pluralize_string('Day',(diff_seconds/(24*60*60)).ceil)})"
    elsif diff_seconds != 0
      "#{sprintf '%02d',(diff_seconds/3600).to_i}:#{sprintf '%02d',((diff_seconds%3600)/60).to_i}"
    else
      "00:00"
    end
  end

  def day_conversion(sec)
    sec.to_f/(24*60*60).to_f
  end

  def pluralize_string(string, int_value)
    int_value != 1 ? string.pluralize : string.singularize
  end

  def display_total_hour_and_min(seconds)
    return "00:00" unless seconds.to_f > 0.00
    # if seconds !=0 && @include_day == 'true'
    #   "#{sprintf '%02d',(seconds/3600).to_i}:#{sprintf '%02d',((seconds%3600)/60).to_i} ( #{(seconds/(24*60*60)).ceil} #{pluralize_string('Day',(seconds/(24*60*60)).ceil)})"
    # else
      "#{sprintf '%02d',(seconds/3600).to_i}:#{sprintf '%02d',((seconds%3600)/60).to_i}"
    # end
  end

  def find_second_diff(actual_date, dispatch_date, delivered_at)
    return 0 unless actual_date.present?
    if dispatch_date.present? && delivered_at.present? && (actual_date.to_date == dispatch_date.to_date) && (actual_date.to_date == delivered_at.to_date)
      (delivered_at - dispatch_date).to_f
    elsif dispatch_date.present? && actual_date.to_date == dispatch_date.to_date
      (actual_date.end_of_day - dispatch_date).to_f
    elsif delivered_at.present? && actual_date.to_date == delivered_at.to_date
      (delivered_at - actual_date.beginning_of_day).to_f
    else
      0
    end
  end

  def get_record_array
    @record_array.each do |rec|
      @selected_columns.each do |sel_col|
        if HOUR_MIN_ATTRIBUTES.include?(sel_col) && !(rec.send sel_col).blank? && !((rec.send sel_col).is_a? String)
          rec[sel_col] = get_time_diff(rec.send sel_col)
        end
      end
    end
  end

  def list_of_attributes
    @list_of_attributes
  end

  def generate_report
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end
end
