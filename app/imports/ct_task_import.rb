class CtTaskImport < BaseImport
  FIELDS = {
    'task_id'                   => {title: 'Task ID', mandatory: true, cname: 'id', primary: true},
    'sub_task_id'               => {title: 'Sub Task ID', type: :integer },
    'event_type'                => {title: 'Event Type', mandatory: true, type: :string},
    'service_provider_id'       => {modifier: proc {|i,x,v| i.creator_company_id }, type: :integer},
    'trip_id'                   => {title: 'Trip ID', type: :integer},
    'lr_id'                     => {title: 'LR ID', type: :integer},
    'consignment_number'        => {title: 'Consignment#', type: :string},
    'current_eta'               => {title: 'Current ETA', type: :datetime},
    'revised_eta'               => {title: 'Revised ETA', type: :datetime},
    'reached_destination_at'    => {title: 'Vehicle Reached Time', type: :datetime},
    'event_date'                => {title: 'Event Date', type: :datetime},
    'event_location'            => {title: 'Event Location', type: :string},
    'delivered_with_exception'  => {title: 'Delivered with exception', type: :boolean},
    'delivered_to'              => {title: 'Delivered To', type: :string},
    'notes'                     => {title: 'Notes', type: :string},
    'reason_for_delay_code_id'  => {title: 'Delivery Delay Reason', modifier: proc{|i,x,v| i.delivery_reason_code_id(x)}},
    'trackable_str'             => {modifier: proc{ |i, x, v| i.get_trackable_str(v['service_provider_id'], v['trip_id'], v['lr_id']) }},
    'current_user_id'           => {modifier: proc{|i,x,v| i.file_upload_user_id}}
  }

  CONFIG = {
    model: Ct::Task,
    type: :transaction,
    save_method:   :upload_update!,
    dbaction:      :update
  }

  def get_trackable_str(service_provider_id, trip_id, lr_id)
    case
    when trip_id.present? then "Manifest:#{trip_id.to_i}"
    when lr_id.present? then "TransportOrder:#{lr_id.to_i}"
    else nil
    end
  end

  def delivery_reason_code_id(reason)
    return nil if reason.blank?
    matcher = Regexp.new(Regexp.escape(sanitize_xlsx_str(reason).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)
    Lr.allowed_delay_reason_list(current_company.try(:id)).detect { |rsn_name, rsn_id| rsn_name.match(matcher) }.try(:last)
  end

  def current_company
    @current_company.presence || User.find_by_id(file_upload_user_id).try(:company)
  end
end
