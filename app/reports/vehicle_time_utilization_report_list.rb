require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehicleTimeUtilizationReportList
  attr_accessor *VehicleTimeUtilizationReportForm::ATTRIBUTES + ['filter_date', 'ran_hours', 'idle_hours']
  attr_reader     :record_array, :ordered_keys, :selected_columns

  PROCURED_FOR          = 'procured_for'
  DISPATCH_DATE         = 'dispatch_date'
  DELIVERY_DATE         = 'delivery_date'
  HOURS_RAN             = 'hours_ran'
  CHALLAN_NO            = 'challan_no'

  ALL_ATTRIBUTES        = [CHALLAN_NO, PROCURED_FOR, DISPATCH_DATE, DELIVERY_DATE, HOURS_RAN]
  TOTALABLE_ATTRIBUTES  = [HOURS_RAN]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = ALL_ATTRIBUTES
    @ordered_keys = ALL_ATTRIBUTES
    @filter_date = @filter_date.to_date if @filter_date.present?
    @current_company = user.employed_by
    @start_date, @end_date = get_date_range('date_range', @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report
    @my_logger.info "REPORT Preparation complete"
  end

	def prepare_report
    @record_array = []
    query = Challan.eager_load(:vehicle)

    if @filter_date.present?
      query = query.where("(Date(dispatch_date) = ? or Date(delivered_at) =?)",@filter_date, @filter_date)
    else
      query = query.where("((dispatch_date Between ? and ?) or (delivered_at Between ? and ?))",@start_date, @end_date_plus_one, @start_date, @end_date_plus_one)
    end

    query = query.where(shipper_id: @current_company.id)
    query = query.where(state: Lr::DELIVERED)

    if @vehicle_number.present?
      query = query.where("vehicles.registration_number = ?", @vehicle_number)
    end

    if @service_provider_id.present?
      query = query.where(service_provider_id: @service_provider_id)
    end

    challans = query.all

    @totalable_columns = TOTALABLE_ATTRIBUTES
    @totalable_columns.select! { |x| x.strip.length > 0 }
    total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    @totalable_columns.each do |totalable_column|
      if total_record_obj.respond_to?("#{totalable_column}=")
        total_record_obj[totalable_column] = 0.0
      end
    end

    challans.each do |ch|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      record_obj[CHALLAN_NO]    = [ch.transport_order_reference, ch]
      record_obj[PROCURED_FOR]  = ch.try(:requestable).try(:number)
      record_obj[DISPATCH_DATE] = get_datetime(ch.dispatch_date)
      record_obj[DELIVERY_DATE] = get_datetime(ch.delivered_at)

      record_obj[HOURS_RAN]     = @filter_date.present? ?
                                  get_list_time_difference(@filter_date, ch.dispatch_date, ch.delivered_at) :
                                  (ch.delivered_at - ch.dispatch_date)

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)

      @totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += @record_array.last[totalable_column].to_f if total_record_obj.respond_to?("#{totalable_column}=") }
    end

      @totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = total_record_obj[totalable_column].to_f if total_record_obj.respond_to?("#{totalable_column}=") }

      add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, @selected_columns)

   end

    def get_list_time_difference(filter_date, dispatch_date, delivery_date)
      if delivery_date.to_date == filter_date && dispatch_date.to_date == filter_date
        delivery_date - dispatch_date
      elsif delivery_date.to_date == filter_date
        delivery_date - filter_date.beginning_of_day
      elsif dispatch_date.to_date == filter_date
        filter_date.end_of_day - dispatch_date
      else
        0
      end
    end
  def get_time_diff(diff_seconds)
    if diff_seconds != 0
      "#{sprintf '%02d',(diff_seconds/3600).to_i}:#{sprintf '%02d',((diff_seconds%3600)/60).to_i}:#{sprintf '%02d',((diff_seconds%3600)%60).to_i}"
    else
      "00:00"
    end
  end

  def list_of_attributes
  	@list_of_attributes
  end

  def generate_report
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
      #############
    return @record_array
  end
end