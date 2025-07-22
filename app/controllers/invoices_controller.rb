# == Schema Information
#
# Table name: invoices
#
#  id                         :integer          not null, primary key
#  number                     :string(40)
#  invoice_date               :datetime
#  due_date                   :datetime
#  submitted_at               :datetime
#  total_charge               :decimal(12, 3)
#  status                     :string(64)
#  customer_id                :integer
#  vendor_id                  :integer
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  customer_facility_id       :integer
#  vendor_facility_id         :integer
#  billing_cycle_code         :string(255)
#  invoice_group              :string(255)
#  invoice_facility_group     :string(255)
#  maker                      :string(255)      default("auto")
#  invoice_addressline_1      :string(255)
#  invoice_addressline_2      :string(255)
#  invoice_addressline_3      :string(255)
#  invoice_city               :string(50)
#  invoice_state              :string(50)
#  invoice_pincode            :string(8)
#  additional_notes_1         :string(255)
#  additional_notes_2         :string(255)
#  additional_notes_3         :string(255)
#  closing_notes              :text
#  publish_to_vendor          :boolean          default(FALSE)
#  publish_to_customer        :boolean          default(FALSE)
#  provided_service_option_id :integer
#  print_group                :string(255)
#  rejection_notes            :text
#
# Indexes
#
#  index_invoices_on_customer_id  (customer_id)
#  index_invoices_on_vendor_id    (vendor_id)
#

class InvoicesController < DesktopController
  before_action :only => [:email_form, :email] {|c| c.authorize_filter([:email_invoice, :view_customer_invoices, :view_vendor_invoices, :view_internal_invoices]) }
  before_action :only => [:sign] {|c| c.authorize_filter(:sign_invoice) }
  before_action :only => [:submit, :export] {|c| c.authorize_filter([:can_submit_invoices, :view_customer_invoices, :view_vendor_invoices, :view_internal_invoices]) }
  before_action :only => [:request_pods_zip] {|c| c.authorize_filter([:prepare_invoice_pods_zip, :view_customer_invoices, :view_vendor_invoices, :view_internal_invoices]) }
  before_action :only => [:index, :show] {|c| c.authorize_filter([:view_customer_invoices, :view_vendor_invoices, :view_internal_invoices]) }
  before_action :only => [:edit, :update, :prepare, :search, :edit_invoice_service, :cancel_form, :edit_invoice_print_layout] {|c| c.authorize_filter([:can_edit_customer_invoice, :can_edit_vendor_invoice]) }
  before_action :only => [:print] {|c| c.authorize_filter([:can_print_invoice, :view_customer_invoices, :view_vendor_invoices, :view_internal_invoices])}
  before_action :only => [:email_form, :email] {|c| c.authorize_filter(:email_invoice) }
  before_action :only => [:submit, :export] {|c| c.authorize_filter(:can_submit_invoices) }
  before_action :only => [:request_pods_zip] {|c| c.authorize_filter(:prepare_invoice_pods_zip) }
  before_action :only => [:index, :show, :edit, :update, :prepare, :search, :edit_invoice_service, :cancel_form] {|c| c.authorize_filter([:view_customer_invoices, :view_vendor_invoices, :view_internal_invoices]) }
  before_action :only => [:print] {|c| c.authorize_filter([:can_print_invoice])}
  before_action :only => [:post_e_invoice, :cancel_e_invoice] {|c| c.authorize_filter([:can_post_einvoice])}
  before_action :set_invoice_type
  before_action :get_invoice,         :except => [:index, :search, :new, :create_invoice, :new_equivalent_invoice, :create_equivalent_invoice, :manage_invoices, :fetch_invoices,:gst_percentage, :customer_book_closure_details, :update_customer_book_closure_date, :update_reasoncodes, :credit_or_debit_notes, :new_credit_or_debit_note, :create_credit_debit_note_invoice]
  before_action :set_menu_to_invoices
  before_action :set_chargeable_charges_summary_array
  before_action :only =>[:customer_book_closure_details] {|c| c.authorize_filter(:can_close_customer_books)}
  before_action :only =>[:unpublish_to_customer, :unpublish_to_vendor] {|c| c.authorize_filter(:can_mark_invoice_not_published_to_customer_or_vendor)}

  MOVE_CONSIGNMENT_COMMANDS = [["Move to next billing cycle", "NEXT_BILLING_CYCLE"],
                               ["Move to another invoice", "SELECTED_INVOICE"],
                               ["Create a new invoice", "NEW_INVOICE"]]
  def index
    @invoices = current_user.active_invoices(@invoice_type, params[:page], @type)
  end

  def credit_or_debit_notes
    @invoices = current_user.active_invoices(@invoice_type, params[:page], @type)
  end

  def new_credit_or_debit_note
    @invoice = Invoice.new
    get_print_layout
    render_facebox_block
  end

  def create_credit_debit_note_invoice
    note = @invoice_type == "customer" ? "Credit Note" : "Debit Note"
    begin  
      @invoice = Invoice.new(params[:invoice])
      @invoice.shipper_id = params[:invoice][:customer_id]
       if @invoice.present? && @invoice.save!

        contract = Contract.where(vendor_id: @invoice.vendor.id).where(customer_id: [@invoice.customer.id, nil]).where(provided_service_option_id: @invoice.provided_service_option_id).select(&:active?).first
        @invoice.update_attributes!(invoice_group: contract.invoice_group) if contract.present? && @invoice.invoice_group.blank?

         flash[:notice] = note + " created successfully."
         redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id=> @invoice.id, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
       else
         flash[:error] = "Unable to create Invoice"
         redirect_to :back
       end
    rescue Exception => e
      _msg = e.message.present? ? "#{e.message}" : "Unable to create " + note
      flash[:error] = _msg
      redirect_to :back
    end
  end

  def new_cr_or_deb_against_invoice_form
    @cr_or_deb_invoice = Invoice.new

    get_print_layout
    render_facebox_block
  end

  def create_cr_or_deb_against_invoice
    note = @invoice_type == "customer" ? "Credit Note" : "Debit Note"
    begin
      @cr_or_deb_invoice = Invoice.new(params[:invoice])
      @cr_or_deb_invoice.shipper_id = @invoice.customer.id
      @cr_or_deb_invoice.customer_id = @invoice.customer.id
      @cr_or_deb_invoice.vendor_id = @invoice.vendor.id

      if @cr_or_deb_invoice.present? && @cr_or_deb_invoice.save!
          contract = Contract.where(vendor_id: @cr_or_deb_invoice.vendor.id).where(customer_id: [@cr_or_deb_invoice.customer.id, nil]).where(provided_service_option_id: @cr_or_deb_invoice.provided_service_option_id).select(&:active?).first
          @cr_or_deb_invoice.update_attributes!(invoice_group: contract.invoice_group) if contract.present? && @cr_or_deb_invoice.invoice_group.blank?

         flash[:notice] = note + " created successfully."
         redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id=> @cr_or_deb_invoice.id, :type => @invoice_type, :invoice_type => @cr_or_deb_invoice.invoice_type, :org_inv => @invoice.id)
      else
         flash[:error] = "Unable to create Invoice"
         redirect_to :back
       end
    rescue Exception => e
      _msg = e.message.present? ? "#{e.message}" : "Unable to create " + note
      flash[:error] = _msg
      redirect_to :back
    end
  end 

  def update_reasoncodes
    pso = ProvidedServiceOption.find_by_id(params[:pso_id])
    transport_order_required =  pso&.service_category_name == "Generic Supplementary" ? "No" : params[:cr_or_deb_invoice].present? ? "No" : "Yes"
    invoice_required = params[:cr_or_deb_invoice].present? ? true : false

    @reason_codes = Invoice.credit_or_debit_reasoncode(params[:reason_code_type], @current_user.company_id, transport_order_required, invoice_required)
    if @reason_codes.present?
      render json: @reason_codes
    else
      render :nothing => true, :status => 200
    end
  end

  def add_tos_to_credit_or_debit_note
      orders = @invoice.transport_orders
      @org_inv = Invoice.where(id: params[:org_inv]).where("customer_id = ? OR vendor_id = ?", current_company_id, current_company_id).last if params[:org_inv].present?

      @transport_orders = orders.paginate(:page=>params[:page],:per_page=>100) if orders.present?
      @transport_order = TransportOrder.where(id: params[:reference_number]).last if params[:reference_number].present?
      render_facebox_block
  end

  def inspect_to_add_tos_credit_or_debit_note
    if params[:lr_number].present?
       _transport_orders = @invoice.find_eligible_challans_or_lrs(params[:lr_number])
       @transport_order  = _transport_orders&.select(&:contract_id) if _transport_orders.present?
       @transport_order = @transport_order.first if @transport_order.present? && @transport_order.size == 1
      if _transport_orders.present? && !@transport_order.present?
        flash[:notice] = "Entered LR/Challan/Trip is not rated"
        redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :invoice_type => @invoice.invoice_type)
      elsif @transport_order.present?
        if @invoice.is_invoice_required_for_credit_or_debit_note? && !@transport_order&.invoice.present?
          flash[:notice] = "Invoice is not present for the Number entered"
          redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :invoice_type => @invoice.invoice_type)
        elsif @invoice.is_invoice_required_for_credit_or_debit_note? && (@transport_order&.invoice.present? && !@transport_order&.invoice.submitted? && !@transport_order&.invoice.closed?)
          flash[:notice] = "Invoice is not submitted for the Number entered"
          redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :invoice_type => @invoice.invoice_type)
        else
        redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :invoice_type => @invoice.invoice_type,  :reference_number => @transport_order.id)
        end
      else
        flash[:notice] = "Enter valid LR/Challan/Trip Number"
        redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :invoice_type => @invoice.invoice_type)
      end
    else
      flash[:notice] = "Enter LR Number"
      redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :invoice_type => @invoice.invoice_type)
    end
  end

  def add_tos_credit_or_debit_note
     to_id = params[:to_id]

     charges = @invoice&.provided_service&.subscribed_charge_types
     charges_attrs = {}
     if charges.present?
       charges.each do |charge|
        charges_attrs[charge] = params["#{charge}"+"_unit_charge"]
       end
     end

     if @invoice.add_to_and_create_sso_bills(to_id, charges_attrs, current_company)
      flash[:notice] = "Added successfully."
      redirect_to invoice_path(:id=> @invoice.id, :type => params[:type], :invoice_type => params[:invoice_type])
     else
      flash[:error] = @invoice&.errors.present? ?  @invoice&.errors.full_messages&.join(",") :  "Unable to add."
      redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id=> @invoice.id, :type => params[:type], :invoice_type => params[:invoice_type])
      end
   end

   def create_bill_credit_or_debit_note
    charges = @invoice&.provided_service&.subscribed_charge_types
     charges_attrs = {}
     if charges.present?
       charges.each do |charge|
        charges_attrs[charge] = params["#{charge}"+"_unit_charge"]
       end
     end

     if @invoice.create_sso_bills_credit_or_debit_note(charges_attrs, current_company)
      flash[:notice] = "Added successfully."
      redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id=> @invoice.id, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
     else
      flash[:error] = @invoice&.errors.present? ?  @invoice&.errors.full_messages&.join(",") :  "Unable to add."
      redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id),:type => @invoice_type, :invoice_type => @invoice.invoice_type)
      end
   end

  def create_bill_against_invoice
    org_inv_id = params[:org_inv_id] if params[:org_inv_id].present?
    if org_inv_id.present?
       charges = @invoice&.provided_service&.subscribed_charge_types
       charges_attrs = {}
       if charges.present?
         charges.each do |charge|
          charges_attrs[charge] = params["#{charge}"+"_unit_charge"]
         end
       end

      if @invoice.add_invoice_and_create_sso_bills(org_inv_id, charges_attrs, current_company)
        flash[:notice] = "Added Invoice and created SSO Bill successfully."
        redirect_to invoice_path(:id=> @invoice.id, :type => params[:type], :invoice_type => params[:invoice_type])
       else
        flash[:error] = @invoice&.errors.present? ?  @invoice&.errors.full_messages&.join(",") :  "Unable to add."
        redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id),:type => @invoice_type, :invoice_type => @invoice.invoice_type)
      end
    end
  end

   def get_charges_for_credit_or_debit_note
    @sso = TransportOrder.find_by_id(params[:sso_id]) if params[:sso_id].present?
    @charges = @invoice&.provided_service&.subscribed_charge_types
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
   end

   def update_charges_sso_credit_or_debit_note
    
    begin
      @sso = TransportOrder.find_by_id(params[:sso_id])

      charges = @invoice&.provided_service&.subscribed_charge_types
      charges_attrs = {}
      if charges.present?
       charges.each do |charge|
        charges_attrs[charge] = params["#{charge}"+"_unit_charge"].to_f
       end
      end

      if @sso.update_charges_credit_or_debit_note(charges_attrs)
        flash[:notice] = "Charges updated successfully."
        redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id),:type => params[:type], :invoice_type => params[:invoice_type])
      else
        flash[:notice] = "Unable to update the charges."
        redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id),:type => params[:type], :invoice_type => params[:invoice_type])
      end
    rescue Exception => e
      _msg = e.message.present? ? "#{e.message}" : "Unable to update the charges."
      flash[:error] = _msg
      redirect_to :back
    end
   end

   def delete_to_from_credit_or_debit_note
    @sso_bill = TransportOrder.find_by_id(params[:sso_id])
    @sso_bill.update_attributes!(invoice_id: nil)

    @sso_bill.supplementary_service_order.delete

    redirect_to add_tos_to_credit_or_debit_note_invoices_path(:id => @invoice.try(:id),:type => @invoice_type, :invoice_type => @invoice.invoice_type)
   end


  def show
    if @invoice.present?
      if params[:search].present?
        search_param = params[:search].downcase.strip.gsub(/^(lr|vhc)/, "").strip
        orders = @invoice.transport_orders.includes(:provided_service).select{|lr| (lr.invoice_number.present? && lr.invoice_number.downcase.include?(search_param)) || (lr.number.present? && lr.number.downcase.include?(search_param)) }
        orders = TripOrder.where(invoice_id: @invoice.id).where(id: Manifest.find_all_by_number(params[:search]).map(&:trip_order_id)).all if orders.blank?
        if orders.blank?
          attach_vehicle_ids = AttachedVehicle.where(vehicle_id: Vehicle.find_all_by_registration_number(search_param).map(&:id)).map(&:id)        
          orders = AttachedVehicleOrder.where(invoice_id: @invoice.id, attached_vehicle_id: attach_vehicle_ids).all if attach_vehicle_ids.present?
        end
        orders = orders.presence || []
      else
        orders = @invoice.transport_orders
      end
      @credit_or_debit_notes = @invoice.credit_or_debit_notes
      @transport_orders = orders.paginate(:page=>params[:page],:per_page=>100)
    else
      flash[:notice] = "No such invoice found."
      redirect_to invoices_path(:type => @invoice_type)
    end
    respond_to do |format|
      format.html
      format.js
    end
  end

  def edit
    get_print_layout
    render_facebox_block
  end

  def edit_invoice_service
    render_facebox_block
  end

  def edit_invoice_print_layout
    get_print_layout
    render_facebox_block
  end

  def update
    Rails.logger.info("Kostner787 :: invoice id: #{@invoice.id} | current_invoice date #{@invoice.invoice_date}")
    if @invoice.update_attributes(params[:invoice])
      Rails.logger.info("Kostner787 :: params = #{params[:invoice]} | updated_invoice date #{@invoice.invoice_date}")
      flash[:notice] = params[:print_layout].blank? ? "Successfully updated invoice." : "Successfully updated invoice print layout."
      redirect_to invoice_path(@invoice, :type => @invoice_type)
    else
      get_print_layout
      params[:print_layout].blank? ? (render :action => 'edit') : (render :action => 'edit_invoice_print_layout')
    end
  end

  def generate_invoice_reference
    begin
      invoice = @invoice.update_invoice_reference
      _next_number = @invoice.number if invoice
      render :json=> { data: _next_number  }
    rescue Exception => e
      render json: e.to_s, status: :unprocessable_entity
    end
  end

  def generate_vendor_invoice_reference
    begin
      invoice = @invoice.update_vendor_invoice_reference
      _next_customer_ref = @invoice.customer_ref_number if invoice
      render :json=> { data: _next_customer_ref  }
    rescue Exception => e
      render json: e.to_s, status: :unprocessable_entity
    end
  end

  def manage_invoices
    common_sp = [{label: current_user&.employed_by&.name, value: current_user&.employed_by&.id}]
    @facility_list_for_common_sp = react_shipper_wise_facility_list(common_sp)[current_user&.employed_by&.id]
    # @groups = current_user.employed_by.active_contracts(params[:type]=="customer" ? CUSTOMER : VENDOR).map(&:invoice_print_group).uniq.compact.map{|cg| {label:cg, value:cg}}.unshift({label: "Select All", value:"nil"})
    @groups = []
    if params[:type] == 'customer'
      @customer_list = current_user.react_shipper_list
      @facility_list_for_customer = react_shipper_wise_facility_list(@customer_list)

      @customer_id = @customer_list.try(:[], 0).try(:[], :value) != 'nil' ? Company.find_by_id(@customer_list.try(:[], 0).try(:[], :value)).try(:id) : 'nil'
    elsif params[:type] == 'internal'
      @customer_id = current_company_id
    else
      @vendors = current_user.employed_by.vendors
      @vendor_list = @vendors.map{|c| {label: c.name, value: c.id}}.unshift({label: "Select All", value: "nil"})
      @facility_list_with_company = react_shipper_wise_facility_list(@vendor_list)
    end
    render layout: "application_react"
  end

  def fetch_invoices
    query = params[:type] == CUSTOMER ? current_user.employed_by.customer_invoices.external : params[:type] == VENDOR ? current_user.employed_by.vendor_invoices.external : current_user.employed_by.customer_invoices.internal
    if !(current_user.facility.is_primary || current_user.has_privilege?(:search_consignment_across_facilities)) && params[:type] == CUSTOMER 
       query = query.where(:shipper_id => current_user.subscribed_customer_ids)
    end
    if params[:type] == CUSTOMER
      query = query.where(shipper_id: params[:company_id]) if params[:company_id] != 'nil'
      query = query.where(customer_facility_id: params[:facility_id]) if params[:facility_id] != 'nil'
      query = query.where(vendor_facility_id: params[:common_sp_facility_id]) if params[:common_sp_facility_id] != 'nil'
    elsif params[:type] == INTERNAL
      query = query.where(shipper_id: params[:company_id], vendor_id: params[:company_id]) if params[:company_id] != 'nil'    
    else
      query = query.where(vendor_id: params[:company_id]) if params[:company_id] != 'nil'
      query = query.where(vendor_facility_id: params[:facility_id]) if params[:facility_id] != 'nil'
      query = query.where(customer_facility_id: params[:common_sp_facility_id]) if params[:common_sp_facility_id] != 'nil'
    end
    query = query.where('invoice_date >= ? AND invoice_date <= ?', params[:from_date].to_date, params[:to_date].to_date) if params[:from_date].present? && params[:to_date].present?
    input_numbers = params[:numbers].split(",").map(&:strip).reject(&:empty?) if params[:numbers].present?
    if input_numbers.present?
      ids_map = input_numbers.map(&:to_i)
      query = query.where(id: ids_map)
    end
    query = query.where(status: params[:status]).where(is_shipx_generated_invoice: [true, nil])
    @data_list = []
    _preload_array = [{vendor_facility: :holds}, {customer_facility: :holds}, :vendor, :customer, :pod_zip_attachment, :pending_revisions]
    _preload_array += [:transport_orders_with_charges, :invoice_charge_line_items, {transport_order_contract: {provided_service_option: :service}}, {transport_order_contracts: {provided_service_option: :service}}] # only for total_charge method
    query.preload(_preload_array).each do |invoice|
        data = {}
        data[:id] = invoice.id
        data[:ref] = invoice.shipx_reference 
        data[:group] = invoice.invoice_group.presence || (params[:type] == CUSTOMER ? invoice.vendor_facility_name : invoice.customer_facility_name)
        data[:vendor_invoice_number] = invoice.vendor_invoice_number
        data[:vendor] = invoice.try(:vendor).try(:name)
        data[:customer] = invoice.try(:customer).try(:name)
        data[:customer_facility_name] = invoice&.customer_facility&.name
        data[:vendor_facility_name] = invoice&.vendor_facility&.name
        data[:invoice_value] = invoice.total_charge
        data[:invoice_date] = formatted_date2(invoice.invoice_date)
        data[:payment_date] = formatted_date2(invoice.due_date)
        data[:status] = invoice.status
        data[:invalid_customer_gst] =  invoice.read_attribute(:customer_gst_number).present? && !TranstechHelper.valid_gst_number?(invoice.read_attribute(:customer_gst_number))
        data[:invalid_vendor_gst] = invoice.read_attribute(:vendor_gst_number).present? && !TranstechHelper.valid_gst_number?(invoice.read_attribute(:vendor_gst_number))
        data[:revision_pending] = invoice.try(:revision_pending?).present?
        data[:can_submit] = invoice.invoice_date < Date.current
        data[:can_email] = invoice.printable?(current_user,params[:type]) && (current_user.employed_by.shipx_customer? || invoice.vendor_id == current_user.employed_by.id)
        data[:check_book_closure] = invoice.check_book_closure_date?
        data[:book_exception] = invoice.check_book_closure_date? ? "" : "Books closed till #{invoice.vendor.customer_book_closure_date}"
        data[:pod_zip_exists] = invoice.try(:pod_zip_attachment).present?
        data[:facility_in_hold] = invoice.vendor_address.try(:is_commercial_hold?) ||  invoice.customer_address.try(:is_commercial_hold?)
        @data_list << data
    end
    respond_to do |format|
      format.json {render json: {invoices: @data_list}, status: 200 }
    end
  end

  def get_all_events
    @events = @invoice.all_events(current_user)
    respond_to do |format|
      format.js
    end
  end

  def show_pending_revisions
    if @invoice.revision_pending? 
       @transport_orders = @invoice.transport_orders.reject{|tr| tr.is_a?(AttachedVehicleOrder)}
       @tasks = @transport_orders.map{|tr| tr.revision_request_headers.map{|c| c.ct_tasks.select{|ct_t|ct_t.status != Ct::Task::CLOSED}}}.flatten
    end
    render_facebox_block
  end

  def show_pods
    @pods = @invoice.pod_transport_orders.map{|_to| _to.respond_to?(:pod) && _to.pod}.compact.paginate(:page=>params[:page],:per_page=>100)
  end

  def mark_as_short_term_credit_form
    ledger_arr = @invoice.eligible_short_term_credit_ledgers_for(current_company)
    @ledgers = ledger_arr.present? ? ledger_arr&.map{|l| [l[0], l[1] ]} : []
    @ledger_balance_json = ledger_arr.present? ? ledger_arr&.map{|l| [l[1], l[2].to_f]}&.to_h&.to_json : []
    render_facebox_block
  end

  def mark_as_short_term_credit
    ledger = Ledger.where(id: params[:invoice][:credit_ledger_id], company_id: current_company_id).last

    if ledger.present? && @invoice.mark_as_short_term_credit_with_error_handling(ledger, current_user) && @invoice.errors.blank?
      flash[:notice] = "Successfully marked as Short Term Credit."
    else
      flash[:error] = @invoice&.errors.present? ?  @invoice&.errors.full_messages&.join(",") :  "Short Term Credit Request Failed"
    end

    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def gst_percentage
    service = ProvidedServiceOption.where(id: params["pso_id"]).last.service
    data = []
    if service.effective_start2 < Date.current
       data << service.try(:cgst_rate2).to_f
       data << service.try(:sgst_rate2).to_f
       data << service.try(:igst_rate2).to_f
    else
       data << service.try(:cgst_rate1).to_f
       data << service.try(:sgst_rate1).to_f
       data << service.try(:igst_rate1).to_f
    end
    render :json=> {value: data }
  end

  def submit
    render_facebox_block
  end

  def post_e_invoice
    if @invoice.process_e_invoice(Invoice::REQUESTED, current_user)
      flash[:notice] = "E-Invoice Request Posted Successfully"
    else
      flash[:error] = "E-Invoice Request Failed"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def cancel_e_invoice
    if params[:cancel].to_s == "true"
      @invoice.update_attributes(params[:invoice])
      if @invoice.process_e_invoice(Invoice::CANCEL_REQUESTED, current_user)
        flash[:notice] = "E-Invoice Cancel Request Posted Successfully"
      else
        flash[:error] = "E-Invoice Cancel Request Failed"
      end
      redirect_to invoice_path(@invoice, :type => @invoice_type)
    else
      render_facebox_block
    end
  end

  def unpublish_to_customer
    if @invoice.submitted? && @invoice.unpublish_to_customer
      flash[:notice] = "Invoice Unpublished to customer Successfully."
    else
      flash[:notice] = "Unable to invoice Unpublish to customer"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def unpublish_to_vendor
    if @invoice.submitted? && @invoice.unpublish_to_vendor
      flash[:notice] = "Invoice Unpublished to vendor Successfully."
    else
      flash[:notice] = "Unable to invoice Unpublish to vendor"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def export
    attrs = {occurred_at: params[:invoice][:occurred_at], additional_notes: params[:invoice][:notes]} if params[:invoice].present?  
    if @invoice.exported? || @invoice.submit!(current_company, attrs)
      @export = true if @invoice.export_required?(current_company)
      @transport_orders = @invoice.transport_orders.paginate(:page=>params[:page],:per_page=>100)
      #flash[:notice] = "Successfully exported the invoice"
      render :action => 'show'
    else
      if @invoice.errors.try(:messages).present?
      flash[:error] =  @invoice.errors.messages[:base][0]
      else
      flash[:notice] = "Unable to export the invoice"
      end
      redirect_to invoice_path(@invoice, :type => params[:type], :invoice_type => params[:invoice_type])
    end
  end

  def request_pods_zip
    if !current_user.has_privilege?('prepare_invoice_pods_zip') || !((@invoice_type == CUSTOMER && current_user.has_privilege?(:view_customer_invoices)) || (@invoice_type == VENDOR && current_user.has_privilege?(:view_vendor_invoices)) || (@invoice_type == INTERNAL && current_user.has_privilege?(:view_internal_invoices)))
      flash[:error] = "Permission Denied"
    else
      if @invoice.pod_zip_in_progress 
        flash[:notice] = "PODs Zip creation already in progress"
      else 
        @invoice.delete_pod_attachments
        @invoice.update_attributes({:pod_zip_in_progress => true})
        @invoice.generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice POD Zip creation requested"})
        if SidekiqWorker.is_worker_active?(PreparePodsZipWorker)
          Rails.logger.info "prepare_pods_zip → queued in Sidekiq"
          PreparePodsZipWorker.perform_async(@invoice.id)
        else
          Rails.logger.info "prepare_pods_zip → Sidekiq down, falling back to DelayedJob"
          @invoice.delay.prepare_pods_zip
        end
        flash[:notice] = "PODs zip creation request is placed. Please check after sometime in attachments"
      end
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def new
    @invoice = Invoice.new
    get_print_layout
    render_facebox_block
  end

  def create_invoice
    begin  
      contract = Contract.find_by_id(params[:invoice][:contract_id]) if params[:invoice][:contract_id].present?
      @invoice = contract.create_invoice_from_contract(params[:invoice].merge({is_shipx_generated_invoice: true})) if contract.present?
      _invoice = @invoice.save! if @invoice.present?
       if _invoice.present?
         flash[:notice] = "Successfully created Invoice"
         redirect_to invoice_path(@invoice, :type => @invoice_type)
       else
         flash[:error] = "Unable to create Invoice"
         redirect_to :back
       end
    rescue Exception => e
      _msg = e.message.present? ? "#{e.message}" : "Unable to create Invoice"
      flash[:error] = _msg
      render :action => 'new', :type => @invoice_type
    end
  end

  def new_equivalent_invoice
    @invoice = Invoice.new
    render_facebox_block
  end

  def create_equivalent_invoice
    begin 
      contract = Contract.find_by_id(params[:invoice][:contract_id]) if params[:invoice][:contract_id].present?
      @invoice = contract.create_invoice_from_contract(params[:invoice]) if contract.present?
      if @invoice.present?
        @invoice.publish_to_customer = true 
        @invoice.publish_to_vendor = true 
        _invoice = @invoice.save!
      end
       if _invoice.present?
         flash[:notice] = "Equivalent Invoice is Recorded."
         redirect_to invoice_path(@invoice, :type => @invoice_type)
       else
         flash[:error] = "Unable to Record Equivalent Invoice"
         redirect_to :back
       end
    rescue Exception => e
      _msg = e.message.present? ? "#{e.message}" : "Unable to record Equivalent Invoice"
      flash[:error] = _msg
      render :action => 'new_equivalent_invoice', :type => @invoice_type
    end
  end

  def add_consignments
     return nil unless params[:lr_id].present?
     transport_order = TransportOrder.where(id: params[:lr_id]).last
     if @invoice.add_consignment(transport_order)
      flash[:notice] = "Lr/Challan/Trip/SO #{transport_order.number} added successfully."
      redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id),:type => @invoice_type)
     else
      flash[:notice] = "Unable to add this consignment/SO."
      redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id),:type => @invoice_type)
      end
   end
   def add_service_orders
    return nil unless params[:so_list].present?
    params[:so_list].each do |tr|
      to = TransportOrder.where(id: tr).last
      if @invoice.add_consignment(to)
        next
      else
        number = to.is_a?(SuppServiceOrderBill) ? to&.supplementary_service_order&.number : to&.number
        flash[:notice] = "Unable to add consignment/SO #{number} " 
        redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id),:type => @invoice_type)
      end
    end
    flash[:notice] = "All SOs added successfully"
    redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id),:type => @invoice_type)
   end

  def inspect_to_add_invoice
    if params[:lr_number].present?
       _transport_orders = @invoice.find_eligible_challans_or_lrs(params[:lr_number])
       @transport_order  = _transport_orders&.select(&:contract_id).select { |lr| lr.automatic_charge_computation_required? && lr.edit_charge? } if _transport_orders.present?
       @transport_order = @transport_order.first if @transport_order.present? && @transport_order.size == 1
      if _transport_orders.present? && !@transport_order.present?
        flash[:notice] = "Entered LR/Challan/Trip is not rated"
        redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
      elsif @transport_order.present? 
        if @transport_order.is_prepaid_or_to_pay_lr?
          flash[:notice] = "LR is Prepaid or To Pay"
          redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
        else
          flash[:notice] = nil
          redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :reference_number => @transport_order.id)
        end
      else
        flash[:notice] = "Enter valid LR/Challan/Trip Number"
        redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
      end
    else
      flash[:notice] = "Enter LR Number"
      redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
    end
  end

  #new method here to add sos to invoice
  def inspect_to_add_so_to_invoice
    if params[:lr_number].present?
       #@transport_order = @invoice.find_eligible_sos(params[:lr_number], @invoice_type)
       _transport_orders = @invoice.find_eligible_sos(params[:lr_number])
       @transport_order  = _transport_orders&.select(&:contract_id).select { |lr| lr.automatic_charge_computation_required? && lr.edit_charge? } if _transport_orders.present?
      if _transport_orders.present? && !@transport_order.present? 
          flash[:notice] = "Entered SO is not rated"
          redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
      elsif @transport_order.present?
        flash[:notice] = nil
        if @transport_order.size == 1
          redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type, :reference_number => @transport_order.first.id) 
        else
          redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type =>@invoice_type, :reference_number_list => @transport_order.map{|tr| tr.id})
        end
      else
        flash[:notice] = "Enter valid LR/Challan/Trip/SO Number"
        redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
      end
    else
      flash[:notice] = "Enter LR/SO Number"
      redirect_to add_lr_to_invoice_invoices_path(:id => @invoice.try(:id), :type => @invoice_type)
    end
  end

  def add_lr_to_invoice
      orders = @invoice.transport_orders
      @transport_orders = orders.paginate(:page=>params[:page],:per_page=>100) if orders.present?
      @transport_order = TransportOrder.where(id: params[:reference_number]).last if params[:reference_number].present?
      if params[:reference_number_list].present?
        tr_list = params[:reference_number_list]
        @transport_order_list = []
        tr_list.each{|tr| @transport_order_list.push(TransportOrder.where(id: tr).last)}
      end
  end

  def prepare
    if @invoice.in_progress? && !@invoice.pending_invoice_action? && @invoice.prepare!
      flash[:notice] = "Successfully prepared the invoice"
    else
      event = @invoice.events.detect{|e| !e.valid?}
      error_message = @invoice&.errors.present? ?  @invoice&.errors.full_messages&.join(",") :
                      (event&.errors.present? ? event.errors.full_messages.join(",") : "Unable to prepare the invoice")
      flash[:notice] = error_message
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
  end

  def approve
    if @invoice.pending_approval? && @invoice.approve!
      flash[:notice] = "Invoice approved"
    else
      flash[:notice] = "Unable to approve the invoice"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
  end

  def reject_form
    if @invoice.pending_approval?
      render_facebox_block
    else
      flash[:notice] = "Sorry, this invoice cannot be rejected"
      redirect_to invoice_path(@invoice_type, type: @invoice_type, :invoice_type => @invoice.invoice_type)
    end
  end

  def reject
    if @invoice.pending_approval? && @invoice.reject!(params[:invoice])
      flash[:notice] = "Invoice rejected"
    else
      flash[:notice] = "Unable to reject the invoice"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
  end

  def close
    if @invoice.submitted? && @invoice.close!(current_user,@invoice_type)
      flash[:notice] = "Successfully closed the invoice"
    else
      flash[:notice] = "Unable to close the invoice"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
  end

  def cancel_form
    render_facebox_block
  end

  def cancel
    if @invoice.can_cancel_invoice? && @invoice.cancel!(params[:invoice])
      flash[:notice] = "Invoice Canceled Successfully."
    else
      flash[:notice] = "Unable to cancel the invoice"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type, :invoice_type => @invoice.invoice_type)
  end

  def revise
    if params[:request] && @invoice.submitted?
      @invoice.request_revise
      flash[:notice] = "Successfully Requested for Revise the invoice"
    elsif @invoice.submitted? && @invoice.revise
      flash[:notice] = "Successfully Revised the invoice"
    else
      flash[:notice] = "Unable to Revised the invoice"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def recompute_tax
    if @invoice.editable? && @invoice.can_recompute_tax?
      @invoice.recompute_tax
      flash[:notice] = "Tax Recompute of charges may take some time, please check later."
    else
      flash[:error] = "Unable to Recompute Taxes"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def export_file
    if @invoice.can_export_file?
      _xml = @invoice.export_xml(current_company)
      if _xml.present? 
        send_data _xml, :type => 'text/xml; charset=UTF-8', :disposition => "attachment; filename=#{@invoice.export_file_name}"
      else
        render :nothing => true, :status => 200
      end
    end
  end

  def request_export_file
    if @invoice.can_export_file?
      js_redirect_to export_file_invoice_path(id: params[:id], type: params[:type])
    else
      render :nothing => true, :status => 200
    end
  end

  def get_invoice_print_layout
    @print_format_names = @invoice.invoice_print_formats
    render_facebox_block
  end

  def print
    if current_company.id == @invoice.shipper_id
      print_xml = @invoice.vendor_print_xml
      companies = [@invoice.vendor_id, @invoice.shipper_id].compact.uniq
    elsif current_company.type == "ServiceProvider" &&  !((ShipxCustomer.pluck(:company_id).include? current_company.id) == true) && current_company.users.present?
      print_xml = @invoice.vendor_print_xml
      companies = [@invoice.vendor_id, @invoice.shipper_id].compact.uniq
    else
      print_xml = @invoice.customer_print_xml(nil, "print")
      companies = [@invoice.shipper_id, @invoice.vendor_id].compact.uniq
    end
    @invoice.generate_e_invoice_qrcode if @invoice.e_invoice_code.present?
    render_print @invoice.print_template, print_xml, companies, @invoice.print_group, @invoice.invoice_date, params[:print_format_name]
  end
  
  def sign
    if !current_user.has_privilege?('sign_invoice') || !@invoice.can_digitally_sign?
      flash[:error] = "Permission denied to sign invoice"
    else
      if SidekiqWorker.is_worker_active?(SignInvoicePdfWorker)
        Rails.logger.info("Invoice Controller---Sign---SignInvoicePdfWorker---")
        SignInvoicePdfWorker.perform_async(@invoice.id, current_user.id, current_company.id)
      else
        Rails.logger.info("Invoice Controller---Sign---DelayedJob---")
        @invoice.delay.sign_invoice_pdf(current_user, current_company.id)
      end
      flash[:notice] = "Job was sucessfully submitted to sign invoice pdf. Please check for signed pdf in attachments after some time."
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
  end

  def email_form
    @email_ids = ""
    if @invoice_type.upcase == "CUSTOMER"
      users = @invoice.try(:customer_facility).try(:users)
      @email_ids = users.map{ |u| u.email}.compact.join(', ').gsub(/, $/, '') if users.present?
    elsif @invoice_type.upcase == "VENDOR"
      users = @invoice.try(:vendor_facility).try(:users)
      @email_ids = users.map{ |u| u.email}.compact.join(', ').gsub(/, $/, '') if users.present?
    end
    render_facebox_block 
  end

  def email
    if !current_user.has_privilege?('email_invoice')
      flash[:error] = "Permission Denied"
    else
      if params[:email_ids].present?
        email_ids = [params[:email_ids]].flatten
      else 
        flash[:error] = "Please provide email id"
        redirect_to invoice_path(@invoice, :type=> @invoice_type)
        return
      end
      include_pod_zip_in_email = params['include_pod_zip'].present? && params['include_pod_zip'] == "true" ? true : false
      if SidekiqWorker.is_worker_active?(GenerateInvoicePdfWorker)
        Rails.logger.info("invoice-controller---GeneratePdfSendMailWorker---")
        GenerateInvoicePdfWorker.perform_async(@invoice.id, email_ids, current_company.id, current_user.id, include_pod_zip_in_email)
      else
        Rails.logger.info("invoice-controller---delayed-job---")
        @invoice.delay.generate_pdf_and_send_email(email_ids, current_company.id, current_user, include_pod_zip_in_email)
      end
        flash[:notice] = "Job was sucessfully submitted to send email"
    end
    redirect_to invoice_path(@invoice, :type => @invoice_type)
    #render :nothing => true, :status => 200
  end

  def edit_invoice_charge
    @invoice_charge_line_item = @invoice.invoice_charge_line_items.find(params[:invoice_charge_line_item_id])
    render_facebox_block
  end

  def update_invoice_charge
    if @invoice.update_invoice_charge_line_item(params[:invoice_charge_line_item])
      flash[:notice] = "Successfully updated the charge"
      redirect_to invoice_path(@invoice, :type => @invoice_type)
    else
      render 'edit_invoice_charge'
    end
  end

  def new_invoice_charge
    @invoice_charge_line_item = @invoice.invoice_charge_line_items.new
    render_facebox_block
  end

  def create_invoice_charge
    if @invoice.create_invoice_charge_line_item(params[:invoice_charge_line_item])
      flash[:notice] = "Successfully added the charge"
      redirect_to invoice_path(@invoice, :type => @invoice_type)
    else
      render 'new_invoice_charge'
    end
  end

  def move_consignments
    if params[:command].present? && params[:consignments].to_a.compact.present?
      case params[:command]
      when "NEXT_BILLING_CYCLE"
        params[:consignments].each do |id|
          consignment = TransportOrder.find_by_id(id)
          @target_invoice = consignment.move_to_next_billing_cycle!
        end
      when "SELECTED_INVOICE"
        @target_invoice = Invoice.find(params[:target_invoice])
        params[:consignments].each do |id|
          consignment = TransportOrder.find_by_id(id)
          consignment.transfer_to_invoice!(@target_invoice)
        end
      when "NEW_INVOICE"
        consignment = TransportOrder.find_by_id(params[:consignments].try(:first))
        @target_invoice = Invoice.fetch_or_create_from_transport_order(consignment, {maker: Invoice::MAKER_MANUAL, invoice_date: Date.current.to_time}, false, true) if consignment.present?
        params[:consignments].each do |id|
          consignment = TransportOrder.find_by_id(id)
          consignment.transfer_to_invoice!(@target_invoice)
        end
      end
      flash[:notice] = create_safe_text_with_link("Consignments moved to invoice", @target_invoice.number, invoice_path(@target_invoice, type: @invoice_type))
    else
      flash[:error] = "Please select one or more consignments first"
    end
    redirect_to invoice_path(@invoice, type: @invoice_type)
  end

  def search
    @search_result = true
    @display_query = params[:q]
    @referer = params[:referer]
    q  = params[:q]
    sender = params[:type] == "customer"
    if q.present?
        cond_array = Invoice.search_related_invoices(current_user,q, params[:type])
        if params[:type] == "customer"
          invoices = Invoice.eager_load(:transport_order_contract).where(vendor_id: current_company.id).where(*cond_array).limit(DEFAULT_SEARCH_PAGE_SIZE)
        elsif params[:type] == "vendor" && !current_user.employed_by.shipx_customer?
          invoices = Invoice.eager_load(:transport_order_contract).where(customer_id: current_company.id).where(*cond_array).where(status: Invoice::CUSTOMER_DASHBOARD_STATUSES).limit(DEFAULT_SEARCH_PAGE_SIZE)
        else
          invoices= Invoice.eager_load(:transport_order_contract).where(customer_id: current_company.id).where(*cond_array).limit(DEFAULT_SEARCH_PAGE_SIZE)
        end
      if invoices.blank?
        query = sender ? "sender:#{current_company.id}" : "recipient:#{current_company.id}"
        query = query + current_user.add_data_security_to_invoice_search(params[:type])
        query = query + " #{q}"
        search = ActsAsXapian::Search.new([Invoice], query, :limit => DEFAULT_SEARCH_PAGE_SIZE, :sort_by_ascending => false)
        invoices = search.results.collect { |result| result[:model] }.compact
        facility_type = params[:type] == CUSTOMER ? :vendor_facility_id : :customer_facility_id

        if !current_user.admin? && !current_user.search_across_facilities?
          invoices = invoices.select { |i| current_user.subscribed_facility_ids.include?(i.send(facility_type)) or current_user.subscribed_facility_ids.include?(i&.contract&.bill_processing_facility_id) }
        end

        if params[:type] == "vendor" && !current_user.employed_by.shipx_customer?
          invoices = invoices.select { |i| Invoice::CUSTOMER_DASHBOARD_STATUSES.include?(i.status) }
        end
      end
      type = Invoice::INVOICE_CREDIT_DEBIT_TYPES.include?(params[:invoice_type]) ? [params[:invoice_type]] :  [Invoice::INVOICE_TYPE_STANDARD, nil]

      if invoices.present? && params[:type] != INTERNAL
        invoices = invoices.select{|i| i.customer_id != i.vendor_id} 
      elsif invoices.present? && params[:type] == INTERNAL
        invoices = invoices.select{|i| i.customer_id == i.vendor_id} 
      end

      invoices = invoices.select{|i| type.include?(i.invoice_type)} if invoices.present?

      status_order = [Invoice::PREPARED, Invoice::IN_PROGRESS, Invoice::SUBMITTED, Invoice::CLOSED]
      invoices = invoices.sort_by { |inv| [status_order.index(inv.status) || 4, -inv.invoice_date.to_i] }

      @invoices = invoices.paginate :page => 1, :per_page => DEFAULT_SEARCH_PAGE_SIZE
    else
      @invoices = []
    end
    
    if Invoice::INVOICE_CREDIT_DEBIT_TYPES.include?(params[:invoice_type])
        render :action => 'credit_or_debit_notes'
    else
       render :action => 'index'
    end
  end

  def customer_book_closure_details
    @closure_date = current_company.customer_book_closure_date
    today = Date.today
    end_of_prev_month = Date.new(today.year, today.month) - 1
    @update_closure_date = end_of_prev_month if @closure_date.blank? || @closure_date < end_of_prev_month
  end

  def update_customer_book_closure_date
    closure_date = Date.parse(params["closure_date"])
    if current_company.customer_book_closure_date.blank? || (closure_date > current_company.customer_book_closure_date && closure_date <= Date.today)
      current_company.update_attributes(customer_book_closure_date: closure_date)
      flash[:success] = "Book closure date updated sucessfully"
    else
      flash[:error] = "Please select a valid date"
    end
    render json: {closure_date: current_company.customer_book_closure_date}
  end

  private

  def get_print_layout
    companies = [current_company.id]
    companies = companies + [@invoice.vendor.id] if @invoice.vendor.present?
    companies = companies + [@invoice.customer.id] if @invoice.customer.present?
    @references = CustomTemplate.references(companies, 'print', 'invoice_print')
  end


  def get_invoice
    relations_to_preload=[{ :transport_orders => [ :provided_service, {:secondary_transport_orders => [:message_details] }, :charge_line_items,  :payments , :message_details]}, :attachments ] 
    @invoice = Invoice.preload(relations_to_preload).find(params[:id])

    if @invoice.blank? || (!@invoice.visible_to?(current_company.id,@invoice_type) && params[:ignore_validation].blank?)
      flash[:error] = "No such invoice found."
      redirect_to invoices_path
    end
  end

  def set_invoice_type
    if params[:type].present? && params[:type] == CUSTOMER
      @invoice_type = CUSTOMER
    elsif params[:type].present? && params[:type] == INTERNAL
      @invoice_type = INTERNAL
    else
      @invoice_type = VENDOR
    end

    @type = params[:invoice_type].present? ? params[:invoice_type] : Invoice::INVOICE_TYPE_STANDARD
  end

  def set_chargeable_charges_summary_array
    @chargeable_charges_summary_array = @invoice.try(:charges_summary_array,current_company)
  end

  def react_shipper_wise_facility_list(cust_vend_list=[])
    shipper_ids = cust_vend_list.map{|cv| cv[:value]} if cust_vend_list.present?
    companies = Company.where(id: shipper_ids).includes(:facilities)

    @facilities_hash = companies.each_with_object({}) do |company, hash|
      facilities = company.facilities.select(&:is_invoice_facility?).map do |facility|
        { label: "#{facility.name} #{facility.code.present? ? '('+facility.code+')' : '' }", value: facility.id.to_s }
      end
      facilities.unshift({label: "Select All", value: "nil"})
      hash[company.id] = facilities
    end
  end
end
