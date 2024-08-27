class PaymentAccountsController < DesktopController

  before_action :only => [:index, :show, :new, :create, :update, :edit, :activate, :deactivate] {|c| c.authorize_filter([:manage_payment_accounts]) }
  before_action :can_manage_record,  :only => [:show, :edit, :update, :create, :activate, :deactivate] 

  def index
    @entity_type=params[:entity_type]
    @payment_accounts=[]
    case @entity_type
    when PaymentAccount::ENTITY_TYPE_VENDOR
      @payment_accounts = current_company.vendor_and_facilities_payment_accounts
    when PaymentAccount::ENTITY_TYPE_DRIVER
      @payment_accounts = current_company.drivers_payment_accounts
    when PaymentAccount::ENTITY_TYPE_CUSTOMER
      @payment_accounts = current_company.customers_and_facilities_payment_accounts
    else
      @payment_accounts = current_company.self_and_facilities_payment_accounts
      @entity_type = PaymentAccount::ENTITY_TYPE_COMPANY
    end
    @payment_accounts
  end

  def show
  end

  def edit
    @entity_type = params[:entity_type]
  end

  def update
    if @payment_account.update_attributes(params[:payment_account])
        @entity_type = params[:entity_type]
        redirect_to payment_accounts_url(entity_type: @entity_type), notice: 'Payment Account was successfully updated.'
    else
        render action: "edit" 
    end
  end 

  def create
    @entity_type = params[:entity_type] 
    if @payment_account.save
       @payment_account.generate_payment_account_event({event_type: Event::PAYMENT_ACCOUNT_CREATED, description: "Payment account created." }, current_user)
      redirect_to payment_accounts_url(entity_type: @entity_type), notice: 'Payment Account was successfully created.'
    else
      case @entity_type
        when PaymentAccount::ENTITY_TYPE_VENDOR
          @vendors_list =  []
          @facilities_list = []
          all_vendors_facilities = {}
          all_vendors_and_facilities = current_company.vendors.includes(:facilities)
          all_vendors_and_facilities.each do |v|
            vendor_facilities = {id: v.id, name: v.name, facilities: [['NONE', -1]] + v.facilities.map{ |f| [f.facility_name_and_code, f.id ] } }
            all_vendors_facilities[v.id] = vendor_facilities
            @vendors_list.push([v.name, v.id])
          end
          @vendors_facilities_json = all_vendors_facilities.to_json
          all_vendors_facilities[@vendors_list.first[1]][:facilities].each{|f| @facilities_list.push(f)}
        when PaymentAccount::ENTITY_TYPE_DRIVER
          @drivers_list = []
          current_company.drivers.each{ |d| @drivers_list.push(["#{d.name} (#{d.mobile_number})", d.id]) }
        when PaymentAccount::ENTITY_TYPE_CUSTOMER
          @customers_list = []
          @facilities_list = []
          all_customers_facilities = {}
          all_customers_and_facilities = current_company.customers.includes(:facilities)
          all_customers_and_facilities.each do |c|
            customer_facilities = {id: c.id, name:  c.name, facilities: [['NONE', -1]] + c.facilities.map { |f| [f.facility_name_and_code, f.id ] } }
            all_customers_facilities[c.id] = customer_facilities
            @customers_list.push([c.name, c.id])
          end
          @customers_facilities_json = all_customers_facilities.to_json
          all_customers_facilities[@customers_list.first[1]][:facilities].each{|f| @facilities_list.push(f)}
        else
          @facilities_list = [['NONE', -1]]
          current_company.facilities.each{ |f| @facilities_list.push([f.facility_name_and_code, f.id])}
          @entity_type = PaymentAccount::ENTITY_TYPE_COMPANY
        end
       render action: "new"
    end
  end

  def deactivate
    @payment_account.active = false
    note = @payment_account.save ? 'Payment Account was successfully deactivated.' : 'Error deactivating Payment Account.'
    @entity_type = params[:entity_type]
    redirect_to payment_accounts_url(entity_type: @entity_type), notice: note
  end

  def activate
    @payment_account.active = true
    note = @payment_account.save ? 'Payment Account was successfully activated.' : 'Error activating Payment Account.'
    @entity_type = params[:entity_type]
    redirect_to payment_accounts_url(entity_type: @entity_type), notice: note
  end
    

  def destroy
    note = @payment_account.destroy ? 'Payment Account was successfully deleted.' : 'Error deleting Payment Account.'
    @entity_type = params[:entity_type]
    redirect_to payment_accounts_url(entity_type: @entity_type), notice: note
  end

  def new
    @entity_type = params[:entity_type]
    case @entity_type
    when PaymentAccount::ENTITY_TYPE_VENDOR
      @vendors_list =  []
      @facilities_list = []
      all_vendors_facilities = {}
      all_vendors_and_facilities = current_company.vendors.includes(:facilities)
      all_vendors_and_facilities.each do |v|  
        vendor_facilities = {id: v.id, name: v.name, facilities: [['NONE', -1]] + v.facilities.map{ |f| [f.facility_name_and_code, f.id ] } }
        all_vendors_facilities[v.id] = vendor_facilities
        @vendors_list.push([v.name, v.id])
      end
      @vendors_facilities_json = all_vendors_facilities.to_json
      all_vendors_facilities[@vendors_list.first[1]][:facilities].each{|f| @facilities_list.push(f)}
    when PaymentAccount::ENTITY_TYPE_DRIVER
      @drivers_list = []
      current_company.drivers.each{ |d| @drivers_list.push(["#{d.name} (#{d.mobile_number})", d.id]) }
    when PaymentAccount::ENTITY_TYPE_CUSTOMER
      @customers_list = []
      @facilities_list = []
      all_customers_facilities = {}
      all_customers_and_facilities = current_company.customers.includes(:facilities)
      all_customers_and_facilities.each do |c|
        customer_facilities = {id: c.id, name:  c.name, facilities: [['NONE', -1]] + c.facilities.map { |f| [f.facility_name_and_code, f.id ] } }
        all_customers_facilities[c.id] = customer_facilities
        @customers_list.push([c.name, c.id])
      end
      @customers_facilities_json = all_customers_facilities.to_json
      all_customers_facilities[@customers_list.first[1]][:facilities].each{|f| @facilities_list.push(f)}
    else
      @facilities_list = [['NONE', -1]]
      current_company.facilities.each{ |f| @facilities_list.push([f.facility_name_and_code, f.id])}
      @entity_type = PaymentAccount::ENTITY_TYPE_COMPANY
    end
    @payment_account = PaymentAccount.new
  end

  def event_details
    @payment_account  = PaymentAccount.where(id: params[:id]).last
    render_facebox_block
  end


private

  def can_manage_record
    if params[:id].present?
      @payment_account = PaymentAccount.find_by_id(params[:id])
      return false unless @payment_account.present?  # Id passed but no payment_account exists
    elsif params[:payment_account].present?
      @payment_account = PaymentAccount.new(params[:payment_account]) # Only for create 
      unless @payment_account.payment_account_entity_type.present?
        vendor_id = params[:vendor_id]
        customer_id = params[:customer_id]
        facility_id = params[:facility_id]
        logger.info("vendor_id: #{vendor_id.to_s}; facility_id: #{facility_id.to_s}")
        if !vendor_id.present? && !customer_id.present? && facility_id == "-1"
          @payment_account.payment_account_entity_type = 'Company'
          @payment_account.payment_account_entity_id = current_company.id
        elsif facility_id != "-1"
          @payment_account.payment_account_entity_type = 'Facility'
          @payment_account.payment_account_entity_id = facility_id.to_i
        elsif (vendor_id.present? || customer_id.present?) && facility_id == "-1" 
          @payment_account.payment_account_entity_type = 'Company'
          @payment_account.payment_account_entity_id = (vendor_id.presence || customer_id).to_i
        else
          logger.info("Do not reach here")
        end
      end
    else
      logger.info("niether id nor payment account params were found")
      redirect_to payment_accounts_url, notice: "Payment Account Not Found"
      return false
    end

    @payment_account_entity = @payment_account.payment_account_entity
    unless @payment_account_entity.present?
      logger.info("Not found #{@payment_account.payment_account_entity_type}: #{@payment_account.payment_account_entity_id}")
      redirect_to payment_accounts_url, notice: "Not Found"
      return false
    end
    if @payment_account_entity.kind_of?(Company)
      unless [current_company.id, current_company.vendor_ids, current_company.customer_ids].flatten.include?(@payment_account_entity.id)
        redirect_to payment_accounts_url(entity_type: @entity_type), notice: "Vendor /Customer Not Found"
        return false
      end
    elsif @payment_account_entity.kind_of?(Facility)
      unless [current_company.facility_ids, current_company.vendors.includes(:facilities).map{|v| v.facility_ids}, current_company.customer_facility_ids].flatten.include?(@payment_account_entity.id)
        redirect_to payment_accounts_url(entity_type: @entity_type), notice: "Facility Not Found"
        return false
      end
    elsif @payment_account_entity.kind_of?(Driver)
      unless current_company.driver_ids.include?(@payment_account_entity.id)
        redirect_to payment_accounts_url(entity_type: @entity_type), notice: "Driver Not Found"
        return false
      end
    else 
      logger.info("#{@payment_account.payment_account_entity_type} not Supported for Payment Accounts")
      redirect_to payment_accounts_url(entity_type: @entity_type), notice: "Payment Account Not Supported for this entity"
      return false
    end
  end

end
