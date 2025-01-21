class Partners::PartnersController < Partners::RelationshipsController
  # before_action :management_login_required, :except => [:ajax_new, :create2] 
  before_action :set_partner, :only => [:edit, :show, :update, :add_primary_vendor, :update_primary_vendor, :destroy, :get_all_events, :subscribe_vendor, :unsubscribe_vendor_form, :unsubscribe_vendor]
  before_action :set_company_relation, :only => [:edit, :show]
  before_action :set_company_relation_both, :only => [:destroy]
  before_action :management_or_manage_permission, :except => [:ajax_new, :create2, :advanced_search, :execute_advanced_search, :get_company_details, :get_facility_details, :create_new_branch, :create_new_company ]
  before_action :only => [:edit, :new, :destroy]  {|c| vendor? ? c.authorize_filter(check_vendor_privilege, current_user.is_management?) : c.authorize_filter(nil, skip_check=true)} #Log the entry & skip_check
  before_action :only => [:index, :search, :show] {|c| vendor? ? c.authorize_filter([:can_view_vendors, :manage_vendors], current_user.is_management?) : c.authorize_filter(nil, skip_check=true)}
  before_action :only => [:subscribed_vendors] {|c| c.authorize_filter([:can_manage_vendor_subscription, :can_view_vendor_subscription], current_user.is_management?) }
  before_action :only => [:subscribe_vendor, :unsubscribe_vendor] {|c| c.authorize_filter(:can_manage_vendor_subscription, current_user.is_management?) }
  before_action :only => [:subscribed_customers, :add_customer_to_branch] {|c| c.authorize_filter(:can_add_customer_to_branch) }

  #filter_access_to :all, :model => 'Company'

  def index
    if current_company_is_a_shipper?
      @partners = vendor? ? @current_company.shippers_transporters : @current_company.shippers_companies
    else
      if params[:entity] == 'Facility'
        if vendor?
           @partners =  @current_company.vendor_branches
        elsif hub_company?
           @partners =  @current_company.hub_branches
        else
           @partners = @current_company.customer_branches(params[:type])
        end
        @partners = @partners.where('companies.state in (?)', [Company::CREATED_STATE,Company::ACTIVE_STATE,"suspended"])
        @partners = @partners.joins(:tags).where("tags.id in (?)", current_user.company_classification_tags.map(&:id)) if current_user&.company_classification_tags.present?
      else
        if vendor?
           @partners =  @current_company.vendors
           @partners =  @partners.joins(:tags).where("tags.id in (?)", current_user.company_classification_tags.map(&:id)) if current_user&.company_classification_tags.present?
        elsif hub_company?
           @partners =  @current_company.hub_companies
           @partners =  @partners.joins(:tags).where("tags.id in (?)", current_user.company_classification_tags.map(&:id)) if current_user&.company_classification_tags.present?
        else
           @partners = @current_company.customer_companies(params[:type])
           @partners =  @partners.joins(:tags).where("tags.id in (?)", current_user.company_classification_tags.map(&:id)) if current_user&.company_classification_tags.present?
           @partners =  @partners.preload(:vendors) if params[:type].try(:downcase) != "secondary"
        end
        @partners = @partners.where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE,"suspended"]).uniq
        @partners =  @partners.joins(:tags).where("tags.id in (?)", current_user.company_classification_tags.map(&:id)) if current_user&.company_classification_tags.present?
      end
    end
    @partners = @partners.order('created_at DESC').paginate(page: params[:page], per_page: 30)
    @partners
  end

  def subscribed_vendors
    @partners =  @current_company.vendors.joins(:subscribed_branches).where("vendor_branch_relationships.facility_id in (?)", current_user.facility_ids).order('created_at DESC')
    @partners =  @partners.uniq.paginate(page: params[:page], per_page: 30)
    @partners
  end

  def subscribe_vendor_form
    render_facebox_block
  end

  def subscribe_vendor
    begin
     @partner.create_vendor_branch_relationships_for(params)
     flash[:notice] = "Successfully subscribed vendor to the facility."
    rescue Exception => e
     flash[:error]  = e.message.present? ? e.message : "Unable to subscribe."
    end
    redirect_to subscribed_vendors_partners_path(:partner => VENDOR, entity: SUBSCRIBED_VENDORS)
  end

  def unsubscribe_vendor_form
    @subscribed_branches = @partner.subscribed_branches
    render_facebox_block
  end

  def unsubscribe_vendor
    begin
     @partner.destroy_vendor_branch_relationships(params)
     flash[:notice] = "Successfully removed facility from vendor."
    rescue Exception => e
     flash[:error]  = e.message.present? ? e.message : "Unable to unsubscribe."
    end
    redirect_to subscribed_vendors_partners_path(:partner => VENDOR, entity: SUBSCRIBED_VENDORS)
  end

  def subscribed_customers
    @primary_customer_facilities   = Facility.where(company_id: current_company.primary_customer_ids.uniq, inventory_facility_id: current_user.primary_facility&.id)
    @secondary_customer_facilities = Facility.where(company_id: current_company.secondary_customer_ids.uniq, inventory_facility_id: current_user.facility_ids)

    @customer_facilities = @primary_customer_facilities + @secondary_customer_facilities
    params[:entity] = "subscribed_customers"
    @customer_facilities = @customer_facilities.uniq.paginate(page: params[:page], per_page: 30)
  end

  def add_customer_to_branch_form
    @partner = Shipper.new
    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @include_self = has_privilege?(:create_primary_customer)
    @facility_primary_user = @facility_user.build_user
    render_facebox_block
  end

  def add_customer_to_branch
    begin
     current_company.create_facility_and_add_customer_to_branch(params)
     flash[:notice] = "Successfully added customer the branch."
    rescue Exception => e
      error_message = e.message
      flash[:error]  = error_message
      @partner  = current_company.customers.where(id: params["add_customer_to_branch"]["id"]).last
      @facility = @partner.facilities.new(params["add_customer_to_branch"]["facilities"]) if @partner.present?
      @facility_user = @facility.facility_users.build if @facility.present?
      @facility_primary_user = @facility_user.build_user(params["add_customer_to_branch"]["facilities"]["facility_users_attributes"]["0"]["user_attributes"]) if @facility_user.present?
    end
    if @facility.present?
     render :action => 'add_customer_to_branch_form'
    else
     redirect_to subscribed_customers_partners_path(:partner => CUSTOMER, entity: SUBSCRIBED_CUSTOMERS)
    end
  end

  def show
    @is_primary_customer = current_company.primary_customers.where(id: @partner.id).present?
    @branches = @partner.branches
    @audits = @partner.audits.descending.limit(5)
  end

  def new
    if vendor?
      @partner = ServiceProvider.new
    elsif hub_company?
      @partner = HubCompany.new
    else
      @partner =  Shipper.new
    end
    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @include_self = false
    @facility_primary_user = @facility_user.build_user
  end

  def ajax_new_with_service
    @partner = vendor? ? ServiceProvider.new : Shipper.new
    get_requestable(params[:requestable_type],params[:requestable_id])
    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @include_self = has_privilege?(:create_primary_customer)
    @facility_primary_user = @facility_user.build_user
    render_facebox_block
  end

  def get_requestable(requestable_type,requestable_id)
    if requestable_type == TransportOrder.to_s
      @requestable = TransportOrder.find_by_id(requestable_id)
    elsif requestable_type == Request.to_s
      @requestable = Request.find_by_id(requestable_id)
    elsif requestable_type == Manifest.to_s
      @requestable = Manifest.find_by_id(requestable_id)
    end
  end

  def transporters
    @partner = @current_company.customers.find_by_id(params[:shipper_id])
    @is_primary_customer = current_company.primary_customers.where(id: @partner.id).present?
    @shipper_lanes = @current_company.lanes.where(shipper_id: @partner.id).where("EXISTS (select '1' from lane_service_providers where lane_service_providers.lane_id = coordinate_pairs.id)")
  end

  def create_with_service
    respond_to do |format|
      begin
        get_requestable(params[:requestable_type],params[:requestable_id])
        input_params   = (vendor? ? params[:service_provider] : params[:shipper]) if params.present?
        _code = input_params[:code].presence || [nil, ""]
        company = Company.where(name: input_params[:name], code: _code).first
          if company.present?
            @partner  = company
            flag, error_message, @facility, @facility_primary_user = current_company.add_facility_user_and_relationship(input_params, @partner, @partner_type )
            @facility_user = @facility.facility_users.where(user_id: @facility_primary_user.try(:id)).first if @facility.present?
          else
            @partner = vendor? ? ServiceProvider.new(input_params) : Shipper.new(input_params)
            @facility = @partner.facilities[0]
            @facility_user = @facility.facility_users[0]
            @facility_primary_user=@facility_user.user
          end
          if @partner.present?
            @partner.save!
            @partner.approve! unless @partner.active?
            truck_category = @partner.serviced_truck_categories.find_by_truck_category_id(params[:truck_category_id]) if params[:truck_category_id].present?
            @partner.serviced_truck_categories.create(truck_category_id: params[:truck_category_id]) if truck_category.blank? && params[:truck_category_id].present?
            provided_service = @partner.provided_services.find_by_service_id(params[:service_id])
            if provided_service.blank?
              provided_service = @partner.provided_services.new(service_id: params[:service_id])
              pso_custom_name = current_company.provided_service_options.detect{|pso| pso.service_option_id.to_s == params[:service_option_id]}.try(:custom_name)
              provided_service.provided_service_options.build(:service_option_id => params[:service_option_id], :custom_name => pso_custom_name)
              provided_service.save
            end
          end
          if error_message.present?
            format.js do
              render_to_facebox :template => "/partners/partners/ajax_new_with_service", :msg => error_message, :partner => @partner_type 
            end
          else
            format.js
          end
      rescue Exception => e
          format.js do
            render_to_facebox :template => "/partners/partners/ajax_new_with_service", :msg => e.to_s, :partner => @partner_type 
          end
      end
    end
  end

  def ajax_new
    @partner = vendor? ? ServiceProvider.new : Shipper.new
    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @include_self = has_privilege?(:create_primary_customer)
    @facility_primary_user = @facility_user.build_user
    render_facebox_block
  end

  # This does put request as well, hence create2 instead of create.
  def create2
    respond_to do |format|
      allowed_types = case
                      when vendor? then ["ServiceProvider"]
                      when hub_company? then ["HubCompany"]
                      else ["Shipper", "ServiceProvider"]
                      end
      input_params   = (vendor? ? params[:service_provider] : hub_company? ?  params[:hub_company] : params[:shipper]) if params.present?
      input_params[:is_secondary] = params[:service_provider].present? ? false :
                            (input_params[:vendor_relationships_attributes] && input_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false") ? true : false
      if input_params.present?
        if params.try(:[],:is_pickup_request).present? && input_params[:vendor_relationships_attributes].present?
          input_params[:vendor_relationships_attributes].each do |key, values|
            if values[:primary_company_id_for_secondary_customer].blank?
              values[:primary_company_id_for_secondary_customer],values[:is_primary_customer] = @current_company.id,true
            end
          end
        end
        input_params[:facilities_attributes].each do |key, values|
          values[:created_for] = vendor? ? "vendor" : (input_params[:vendor_relationships_attributes].present? && input_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false" ? "secondary_customer" : "primary_customer")
        end
        _code = input_params[:code].presence || [nil, ""]
        company = Company.where(name: input_params[:name], code: _code).first
        if company.present? && !allowed_types.include?(company.type)
          flash[:error] = "Company already exist."
          format.html { render :action => "new", :partner => @partner_type }
          format.js do
            render_to_facebox :template => "/partners/partners/ajax_new", :partner => @partner_type 
          end
        elsif company.present?
          @partner  = company
          flag, error_message, @facility, @facility_primary_user = current_company.add_facility_user_and_relationship(input_params, @partner, @partner_type )
        else
          begin
            Company.transaction do
            @partner = vendor? ? ServiceProvider.new(input_params) : hub_company? ? HubCompany.new(input_params) : Shipper.new(input_params)
            @facility = @partner.facilities[0]
            @facility_user = @facility.facility_users[0]
            @facility_primary_user=@facility_user.user
            #start create the multiple groups
            parent_company_id = params.dig('service_provider', 'parent_company')
            service_provider_company_group_ids = params.dig('service_provider', 'company_group_ids')&.reject(&:blank?) #params["service_provider"]["company_group_ids"].reject(&:blank?)
            existing_groups = CompanyGroupCompany.where(
              parent_id: parent_company_id.to_i,
              company_id: params[:id].to_i
            ).pluck(:company_group_id)

            # Collect unique group_ids to avoid multiple updates for the same group_id
            unique_group_ids = service_provider_company_group_ids&.uniq

            # Identify group_ids to delete
            groups_to_delete = existing_groups - (unique_group_ids&.map(&:to_i) || [])


            # Delete records with group_ids to delete
            CompanyGroupCompany.where(
              parent_id: parent_company_id.to_i,
              company_id: params[:id].to_i,
              company_group_id: groups_to_delete
            ).destroy_all

            # Iterate over the unique group_ids
            unique_group_ids&.each do |group_id|
              company_group_company = CompanyGroupCompany.where(
                company_group_id: group_id.to_i,
                parent_id: parent_company_id.to_i,
                company_id: params[:id].to_i
              ).first_or_initialize

              # Update any additional attributes if needed
              # company_group_company.some_attribute = some_value

              # Save the record
              company_group_company.save
            end
            # end multiple group
            flag = @partner.save
            @current_company.create_hub_company_relationships_for(@partner) if flag && hub_company?
            flag = @partner.create_partner_service_option(params[:service_id], @current_company) if @partner.present? && vendor? && params[:service_id].present?
          end
        rescue Exception => e
          error_message = e.message
          flag = false
         end
        end
        if flag == true
          @partner.approve! if vendor? && @partner.created?
          format.html {redirect_to edit_partner_path(@partner, :partner => @partner_type)}
          format.js 
        else
          @partner = @partner || (vendor? ? ServiceProvider.new : hub_company? ? HubCompany.new : Shipper.new)
          @facility = @facility || @partner.build_primary_facility
          @facility_user = @facility_user || @facility.facility_users.build
          @facility_primary_user = @facility_primary_user|| @facility_user.build_user
          @partner.code = nil
          @partner.system_generated_code =nil
          error_message = error_message.present? ? error_message : "Company could not be created, please enter all the mandatory fields"
          format.html { flash.now[:error] = error_message; render :action => "new", :partner => @partner_type }
          format.js do
            render_to_facebox :template => "/partners/partners/ajax_new", :msg => error_message, :partner => @partner_type 
          end
        end
      else
        format.html { render :action => "new", :partner => @partner_type }
        format.js do
          render_to_facebox :template => "/partners/partners/ajax_new", :partner => @partner_type
        end
      end
    end
  end

  def edit
    if params[:search]
      branches = @partner.branches.where('name like ? or code like ? or city like ?', "%#{params[:search]}%", "%#{params[:search]}%", "%#{params[:search]}%")
    else
      branches = @partner.branches
    end
    @branches = branches.paginate(:page=>params[:page],:per_page=>30) #.reject{|f| f.is_primary }
    @audits = @partner.audits.descending.limit(5)
    @is_primary_customer = current_company.primary_customers.where(id: @partner.id).present?
    @parent_company_group_company = @partner.company_group_companies.where(parent_id: current_company_id)
    c_type = vendor? ? "vendor" : "customer"
    if @parent_company_group_company.present?
      # Display existing data if @parent_company_group_company is present
      @company_groups = CompanyGroup.where(id: @parent_company_group_company.map(&:company_group_id))
    else
      @company_groups = CompanyGroup.where(company_type: [c_type, "", nil], holder_id: current_company_id)
    end
  end

    # def update
  #   company_params = params[:service_provider].present? ? params[:service_provider] :  params[:hub_company].present? ?  params[:hub_company] : params[:shipper]
  #   if (company_params[:vendor_relationships_attributes] && company_params[:vendor_relationships_attributes]&.values&.first[:is_primary_customer] == "false") &&
  #       current_company.primary_customers.where(id: params[:id]).present? &&
  #       current_company.active_lr_exists_for_company?(params[:id])
  #     flash[:error] = "Primary Customer has active Lr"
  #     @audits = @partner.audits.descending.limit(5)
  #     @branches = @partner.branches.paginate(:page=>params[:page],:per_page=>30)
  #     render :action => "edit", :partner => @partner_type
  #   else
  #     company_params[:is_secondary] = params[:service_provider].present? ? false :
  #                             (company_params[:vendor_relationships_attributes] && company_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false") ? true : false
  #     company_params.merge("parent_id" => current_company_id)
  #     @partner.primary_facility_id = (company_params.delete(:primary_facility_id)).to_i
  #     # if @partner.update_attributes(company_params) #remove for now
  #       parent_company_id = params['service_provider']['parent_company']
  #       # # # Update parent_company_id for associated CompanyGroupCompany instances
  #       # # @partner.company_group_companies.each do |company_group_company|
  #       # #   company_group_company.update_attributes(parent_company_id: parent_company_id)
  #       # # end
  #     if @partner.present?
  #       params["service_provider"]["company_group_ids"].reject(&:blank?).each do |group_id|
  #         company_group_company = CompanyGroupCompany.where(
  #         company_group_id: group_id.to_i,
  #         parent_id: parent_company_id.to_i,
  #         company_id: params[:id].to_i
  #       ).first_or_initialize

  #       # Update any additional attributes if needed
  #       # company_group_company.some_attribute = some_value

  #       # Save the record
  #       company_group_company.save
  #       end

  #       flash[:notice] = "Company details updated"
  #       redirect_to :action => "edit", :partner => @partner_type
  #     else
  #       flash[:error] = "Could not save partner."
  #       @audits = @partner.audits.descending.limit(5)
  #       @branches = @partner.branches.paginate(:page=>params[:page],:per_page=>30) #.reject{|f| f.is_primary }
  #       render :action => "edit", :partner => @partner_type
  #     end
  #   end
  # end

  def update
    company_params = params[:service_provider].present? ? params[:service_provider] :  params[:hub_company].present? ?  params[:hub_company] : params[:shipper]
    if (company_params[:vendor_relationships_attributes] &&
        company_params[:vendor_relationships_attributes]&.values&.first[:is_primary_customer] == "false") &&
       current_company.primary_customers.where(id: params[:id]).present? &&
       current_company.active_lr_exists_for_company?(params[:id])
      flash[:error] = "Primary Customer has active Lr"
      @audits = @partner.audits.descending.limit(5)
      @branches = @partner.branches.paginate(page: params[:page], per_page: 30)
      render action: "edit", partner: @partner_type
    else
      # Manually set the is_secondary attribute based on your conditions
      company_params[:is_secondary] = params[:service_provider].present? ? false :
        (company_params[:vendor_relationships_attributes] &&
        company_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false") ? true : false
      @partner.primary_facility_id = (company_params.delete(:primary_facility_id)).to_i
      # Remove company_group_ids from company_params
      company_params_without_group_ids = company_params.except(:company_group_ids)
      # Manually update the @partner attributes based on company_params_without_group_ids
      @partner.attributes = company_params_without_group_ids
      # Save the record without validations
      if @partner.save(validate: false)  # Use validate: false to skip validations
        parent_company_id = params.dig('service_provider', 'parent_company') || params.dig('shipper', 'parent_company')
        service_provider_company_group_ids = params.dig('service_provider', 'company_group_ids')&.reject(&:blank?) || params.dig('shipper', 'company_group_ids')&.reject(&:blank?)
        existing_groups = CompanyGroupCompany.where(
          parent_id: parent_company_id.to_i,
          company_id: params[:id].to_i
        ).pluck(:company_group_id)

        # Collect unique group_ids to avoid multiple updates for the same group_id
        unique_group_ids = service_provider_company_group_ids&.uniq || []

        # Identify group_ids to delete
        groups_to_delete = existing_groups - unique_group_ids.map(&:to_i)

        # Delete records with group_ids to delete
        CompanyGroupCompany.where(
          parent_id: parent_company_id.to_i,
          company_id: params[:id].to_i,
          company_group_id: groups_to_delete
        ).destroy_all

        # Iterate over the unique group_ids
        unique_group_ids.each do |group_id|
          company_group_company = CompanyGroupCompany.where(
            company_group_id: group_id.to_i,
            parent_id: parent_company_id.to_i,
            company_id: params[:id].to_i
          ).first_or_initialize
          company_group_company.save
        end

        flash[:notice] = "Company details updated"
        redirect_to action: "edit", partner: @partner_type
      else
        flash[:error] = "Could not save partner."
        @audits = @partner.audits.descending.limit(5)
        @branches = @partner.branches.paginate(page: params[:page], per_page: 30)
        render action: "edit", partner: @partner_type
      end
    end
  end

  def destroy
    if @cr.present? && @cr.destroy
      if @cr1.present?
        @cr1.destroy if customer? && !@cr1.vendor.shipx_customer?
        @cr1.destroy if vendor? && !@cr1.customer.shipx_customer?
      end
      flash[:notice] = "Successfully removed company."
    else
      flash[:notice] = "sorry, couldn't remove company."
    end
     redirect_to params[:entity].present? ? partners_path(:partner => @partner_type, :type => @customer_type, :entity => params[:entity]) : partners_path(:partner => @partner_type, :type => @customer_type)
  end

  def get_all_events
    @events = Hold.all_events(@partner, current_user)
    respond_to do |format|
      format.js
    end
  end

#old code
  # def search_for_reference
  #   @partners = []
  #   @display_query = params[:q].to_s.strip
  
  #   if @display_query.present? && @display_query.size >= 3
  #     if vendor?
  #       query = "customer:#{current_company.id} #{@display_query}"
  #     else
  #       is_primary = params[:type].try(:downcase) == "primary"
  #       query = "(vendor:#{current_company.id}) #{@display_query}"
  #     end
  
  #     # Perform Xapian search for company relationships
  #     search = ActsAsXapian::Search.new([CompanyRelationship], query, limit: DEFAULT_SEARCH_PAGE_SIZE)
  #     company_relationships = search.results.collect { |result| result[:model] }.select(&:present?)
  #     Rails.logger.info("here xapian search  #{company_relationships.inspect} --------results------------------------")
  #     # Handle the "Facility" entity search
  #     if params[:entity] == "Facility"

  #       if vendor?
  #         @partners = @current_company.vendor_branches
  #         Rails.logger.info("here xapian search  #{@current_company.id} --------company------------------------")
  #         Rails.logger.info("here xapian search  #{@partners.inspect} --------partners------------------------")
  #       else
          
  #         @partners = @current_company.customer_branches(params[:type])
  #         @partners = @partners.where('is_primary_customer = ?', is_primary) if @partners.present?
  #         Rails.logger.info("here xapian search else #{@current_company.id} --------company------------------------")
  #         Rails.logger.info("here xapian search else  #{@partners.inspect} --------partners------------------------")
  #       end
  
  #       @partners_pre = @partners.where("facilities.name like ?", "%#{@display_query}%") if @partners.present?
  #       Rails.logger.info("here xapian search else  #{ @partners_pre .inspect} --------partners_pre------------------------")
  #       if @partners_pre.size != 0
  #         @partners = @partners_pre
  #       else
  #         @partners = @partners.where("facilities.code like ?", "%#{@display_query}%") if @partners.present?
  #       end
  #     else
  #       # For other types of entities (not "Facility"), get company relationships (from Xapian search)
  #       if vendor?
  #         Rails.logger.info("inside vendore? ")
  #         @partners =  company_relationships.map(&:vendor) if company_relationships.present? rescue []
  #       else

  #         @partners = company_relationships.map(&:customer) if company_relationships.present?  rescue []
  #       end
  #     end
  
  #     # If company_relationships is blank, fall back to database query (as per your original code)
  
  #     if company_relationships.blank?

  #       if vendor?
  #         company_relationships = CompanyRelationship.where('customer_id = ?', current_company.id)
  #                                                    .where('companies.state IN (?)', [Company::CREATED_STATE, Company::ACTIVE_STATE, "suspended"])
  #                                                    .joins(:vendor)  # Use joins for filtering by associated vendor
  #                                                    .where("companies.name LIKE ?", "%#{@display_query}%")
  #       else
  #         company_relationships = CompanyRelationship.where('vendor_id = ?', current_company.id)
  #                                                    .where('is_primary_customer = ?', is_primary)
  #                                                    .where('companies.state IN (?)', [Company::CREATED_STATE, Company::ACTIVE_STATE, "suspended"])
  #                                                    .joins(:customer)  # Use joins for filtering by associated customer
  #                                                    .where("companies.name LIKE ?", "%#{@display_query}%")
  #       end
  #       # Now get the partners from the filtered company relationships
  #       @partners = vendor? ? company_relationships.map(&:vendor) : company_relationships.map(&:customer)
  #     end
      
  #   end
  
  #   # Handling for 'subscribed_customers' and 'subscribed_vendors' entities
  #   if params["entity"] == "subscribed_customers"
  #     @customer_facilities = @partners.map(&:facilities).compact.flatten.uniq
  #     @customer_facilities = @customer_facilities.select { |f| current_user.facility_ids.include?(f.inventory_facility_id) }
  #     @customer_facilities = @customer_facilities.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
  #     render :action => 'subscribed_customers', partner: @partner_type, type: params[:type], entity: params[:entity]
  #   elsif params["entity"] == "subscribed_vendors"
  #     partners = ServiceProvider.where(id: @partners)
  #     @partners = partners.joins(:subscribed_branches).where("vendor_branch_relationships.facility_id in (?)", current_user.facility_ids)
  #     @partners = @partners.to_a.flatten.compact.uniq.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
  #     render :action => 'subscribed_vendors', partner: @partner_type, type: params[:type], entity: params[:entity]
  #   else
  #     @partners = @partners.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
  #     @search_result = true
  #     render :action => 'index', partner: @partner_type, type: params[:type], entity: params[:entity]
  #   end
  # end

  # def search_old
  #   @partners = []
  #   @display_query = params[:q].to_s
  #   @display_query = @display_query.strip

  #   if @display_query.present? && @display_query.size >= 3
  #     if vendor?
  #       query = "customer:#{current_company.id} #{@display_query}"
  #     else
  #       is_primary = params[:type].try(:downcase) == "primary"
  #       query = "(vendor:#{current_company.id}) #{@display_query}"
  #     end

  #     if params[:entity] == "Facility"
  #       if vendor?
  #         @partners =  @current_company.vendor_branches
  #       else
  #         @partners = @current_company.customer_branches(params[:type]) 
  #         @partners = @partners.where('is_primary_customer = ?', is_primary) if @partners.present?
  #       end
  #      @partners_pre = @partners.where("facilities.name like ?", "%#{@display_query}%") if @partners.present?
  #       if @partners_pre.size != 0
  #         @partners = @partners_pre
  #       else
  #         @partners = @partners.where("facilities.code like ?", "%#{@display_query}%") if @partners.present?
  #       end

  #     else
  #       if vendor?
  #         company_relationships = CompanyRelationship.eager_load(:vendor).where('customer_id = ?',current_company.id)
  #         company_relationships = company_relationships.where('companies.state in (?)', [Company::CREATED_STATE,Company::ACTIVE_STATE,"suspended"]).where("companies.name like ?", "%#{@display_query}%") if company_relationships.present?
  #       else
  #         company_relationships = CompanyRelationship.eager_load(:customer).where('vendor_id = ? ',current_company.id)
  #         company_relationships = company_relationships.where('is_primary_customer = ?', is_primary) if company_relationships.present?

  #         company_relationships = company_relationships.where('companies.state in (?)', [Company::CREATED_STATE,Company::ACTIVE_STATE,"suspended"]).where("companies.name like ?", "%#{@display_query}%") if company_relationships.present?
  #       end
  #       company_relationships = CompanyRelationship.where(id: company_relationships) if company_relationships.is_a?(Array)
  #         @partners = vendor? ? (current_user&.company_classification_tags.present? ? company_relationships.joins(vendor: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}).map(&:vendor) : company_relationships.map(&:vendor)) 
  #                     : (current_user&.company_classification_tags.present? ? company_relationships.joins(customer: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}).map(&:customer) : company_relationships.map(&:customer))
  #     end
  #     #query = vendor? ? "customer:#{current_company.id} #{params[:q]}" : "vendor:#{current_company.id} #{params[:q]}"
  #     if company_relationships.blank?
  #       search = ActsAsXapian::Search.new([CompanyRelationship], query, limit: DEFAULT_SEARCH_PAGE_SIZE)
  #       company_relationships = search.results.collect { |result| result[:model] }.select(&:present?)
  #     end
  #   end

  #   if params["entity"] == "subscribed_customers"
  #     @customer_facilities = @partners.map(&:facilities).compact.flatten.uniq
  #     @customer_facilities = @customer_facilities.select { |f| current_user.facility_ids.include?(f.inventory_facility_id) }
  #     @customer_facilities = @customer_facilities.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
  #     render :action => 'subscribed_customers', partner: @partner_type, type: params[:type], entity: params[:entity]
  #   elsif params["entity"] == "subscribed_vendors"
  #     partners = ServiceProvider.where(id: @partners) 
  #     @partners = partners.joins(:subscribed_branches).where("vendor_branch_relationships.facility_id in (?)", current_user.facility_ids)
  #     @partners = @partners.to_a.flatten.compact.uniq.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
  #     render :action => 'subscribed_vendors', partner: @partner_type, type: params[:type], entity: params[:entity]
  #   else
  #     @partners = @partners.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
  #     @search_result = true
  #     render :action => 'index', partner: @partner_type, type: params[:type], entity: params[:entity]
  #  end
  # end


  def search
    @partners = []
    @display_query = params[:q].to_s.strip

    if @display_query.present? && @display_query.size >= 2
      if vendor?
                #   Rails.logger.info("query #{company_relationships.inspect} ------if condition")
        query = "customer:#{current_company.id} #{@display_query}"
         Rails.logger.info("query #{query} ------if condition")
      else
        is_primary = params[:type].try(:downcase) == "primary"
        query = "(vendor:#{current_company.id}) #{@display_query}"
                 Rails.logger.info("query #{query} ------else  condition")
      end

      # Perform Xapian search for company relationships
      search = ActsAsXapian::Search.new([CompanyRelationship], query, limit: DEFAULT_SEARCH_PAGE_SIZE)
      company_relationships = search.results.collect { |result| result[:model] }.select(&:present?)
      # Handle the "Facility" entity search
      if params[:entity] == "Facility"
        if vendor?
          @partners = @current_company.vendor_branches
          Rails.logger.info("here xapian search if   #{@current_company.id} --------company-  -----------------------")
          Rails.logger.info("here xapian search  if     #{@partners.inspect} --------partners----------- -------------")
        else
          @partners = @current_company.customer_branches(params[:type])
          @partners = @partners.where('is_primary_customer = ?', is_primary) if @partners.present?
          Rails.logger.info("here xapian search else #{@current_company.id} --------partner------------------------")
          Rails.logger.info("here xapian search else  #{@partners.inspect} --------below else company------------------------")
        end

        @partners_pre = @partners.where("facilities.name like ?", "%#{@display_query}%") if @partners.present?
        Rails.logger.info("here xapian search else  #{ @partners_pre.inspect} --------partners_pre------------------------")
        if @partners_pre.size != 0
          @partners = @partners_pre

        else
          @partners = @partners.where("facilities.code like ?", "%#{@display_query}%") if @partners.present?
        end
      else
        if vendor?
          @partners = company_relationships.map(&:vendor)
        else
          @partners = company_relationships.map(&:customer)
        end
      end
      if params["entity"] == "subscribed_customers"
        @customer_facilities = @partners.map(&:facilities).compact.flatten.uniq
        @customer_facilities = @customer_facilities.select { |f| current_user.facility_ids.include?(f.inventory_facility_id) }
        @customer_facilities = @customer_facilities.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
        render :action => 'subscribed_customers', partner: @partner_type, type: params[:type], entity: params[:entity]
      elsif params["entity"] == "subscribed_vendors"
        partners = ServiceProvider.where(id: @partners)
        @partners = partners.joins(:subscribed_branches).where("vendor_branch_relationships.facility_id in (?)", current_user.facility_ids)
        @partners = @partners.to_a.flatten.compact.uniq.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
        render :action => 'subscribed_vendors', partner: @partner_type, type: params[:type], entity: params[:entity]
      else
        @partners = @partners.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
        @search_result = true
        render :action => 'index', partner: @partner_type, type: params[:type], entity: params[:entity]
      end
    end
  end

#  def search
#    @partners = []
#    @display_query = params[:q].to_s
#
#    if @display_query.present? && @display_query.size >= 3
#      if vendor?
#        query = "customer:#{current_company.id} #{@display_query}"
#        company_relationships = CompanyRelationship.eager_load(:vendor).where('customer_id = ?',current_company.id)
#      else
#        is_primary = params[:type].try(:downcase) == "primary"
#        query = "(vendor:#{current_company.id}) #{@display_query}"
#        company_relationships = CompanyRelationship.eager_load(:customer).where('vendor_id = ? ',current_company.id)
#      end
#
#      company_relationships = company_relationships.where('is_primary_customer = ?', is_primary) if is_primary
#
#      company_relationships = company_relationships.where('companies.state in (?)', [Company::CREATED_STATE,Company::ACTIVE_STATE,"suspended"]).where("companies.name like ?", "%#{@display_query}%")
#  
#      #query = vendor? ? "customer:#{current_company.id} #{params[:q]}" : "vendor:#{current_company.id} #{params[:q]}"
#      if company_relationships.blank?
#        search = ActsAsXapian::Search.new([CompanyRelationship], query, limit: DEFAULT_SEARCH_PAGE_SIZE)
#        company_relationships = search.results.collect { |result| result[:model] }.select(&:present?)
#      end
#  
#      if params[:entity] == "Facility"
#        company_ids = vendor? ? company_relationships.map(&:vendor_id) : company_relationships.map(&:customer_id)
#        company_ids = company_ids.compact
#        @partners = company_ids.present? ? (current_user&.company_classification_tags.present? ? Facility.where(company_id: company_ids).joins(:tags).where("tags.id in (?)", current_user.company_classification_tags.map(&:id)).order('created_at DESC').limit(DEFAULT_SEARCH_PAGE_SIZE) : Facility.where(company_id: company_ids).order('created_at DESC').limit(DEFAULT_SEARCH_PAGE_SIZE)) : []
#      else
#        company_relationships = CompanyRelationship.where(id: company_relationships) if company_relationships.is_a?(Array)
#          @partners = vendor? ? 
#                      (current_user&.company_classification_tags.present? ? company_relationships.joins(vendor: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}).map(&:vendor) : company_relationships.map(&:vendor)) 
#                      : (current_user&.company_classification_tags.present? ? company_relationships.joins(customer: :tag_relationships).where(tag_relationships: {tag_id: current_user.company_classification_tags.map(&:id)}).map(&:customer) : company_relationships.map(&:customer))
#      end
#    end
#
#    #@partners = vendor? ? company_relationships.map { |r| r.vendor } : company_relationships.map { |r| r.customer }
#    if params["entity"] == "subscribed_customers"
#      @customer_facilities = @partners.map(&:facilities).compact.flatten.uniq
#      @customer_facilities = @customer_facilities.select { |f| current_user.facility_ids.include?(f.inventory_facility_id) }
#      @customer_facilities = @customer_facilities.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
#      render :action => 'subscribed_customers', partner: @partner_type, type: params[:type], entity: params[:entity]
#    elsif params["entity"] == "subscribed_vendors"
#      partners = ServiceProvider.where(id: @partners) 
#      @partners = partners.joins(:subscribed_branches).where("vendor_branch_relationships.facility_id in (?)", current_user.facility_ids)
#      @partners = @partners.flatten.compact.uniq.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
#      render :action => 'subscribed_vendors', partner: @partner_type, type: params[:type], entity: params[:entity]
#    else
#      @partners = @partners.paginate(page: params[:page], :per_page => DEFAULT_SEARCH_PAGE_SIZE)
#      @search_result = true
#      render :action => 'index', partner: @partner_type, type: params[:type], entity: params[:entity]
#   end
#  end

  def add_primary_vendor
    if current_company_is_a_service_provider? && customer?
      @vendor_list, @current_primary_vendor_ids = @current_company.eligible_primary_vendors_for(@partner)
      render_facebox_block
    else
      flash[:notice] = "You don't have permission to view that page."
      redirect_to :action => "edit", :partner => @partner_type
    end
  end

  def update_primary_vendor
    if current_company_is_a_service_provider? && customer?
      company_params = params[:vendor_relationships]
      if @current_company.create_primary_vendor_relationships_for(@partner, company_params)
        flash[:notice] = "Updated successfully"
        redirect_to :action => 'edit', :partner => @partner_type
      else
        @vendor_list, @current_primary_vendor_ids = @current_company.eligible_primary_vendors_for(@partner)
        flash[:error] = "Could not update because of unknown error."
        render :add_primary_vendor, :partner => @partner_type
      end
    else
      flash[:notice] = "You don't have permission to view that page."
      redirect_to :action => "edit", :partner => @partner_type
    end
  end

  def subscribed_vehicle_types
    @unsubscribed_vehicle_types = TruckCategory.fetch_unsubscribed_truck_categories(current_company.id)
    render_facebox_block
  end

  def update_subscribed_truck_categories
    @serviced_truck_categories = ServicedTruckCategory.new(params[:service])
    @serviced_truck_categories.service_provider_id = current_company.id
    respond_to do |format|
      format.json{render json: {status: @serviced_truck_categories.save, name: @serviced_truck_categories.name, id: @serviced_truck_categories.truck_category_id }}
    end
  end

  def create_product_item
    render_facebox_block
  end

  def update_product_item
    respond_to do |format|
      unless Product.check_item_exists(params[:product][:name],current_company.id).present?
        @products = Product.new(params[:product])
        @products.shipper_id = current_company.id
        status = @products.save
        format.json { render json: (status ? @products : @products.errors)}
      else
        format.json { render json: {status: "Product item already exsits."}}
      end
    end
  end

  def advanced_search
    @partner = vendor? ? ServiceProvider.new : Shipper.new

    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @facility_primary_user = @facility_user.build_user

    render_facebox_block
  end

  def execute_advanced_search
    @companies = []
    @partner_name = params[:name].to_s
    @partner_code = params[:code].to_s
    @gst_number = params[:gst_number]
    @pan_number = params[:pan_number]
    @type_of_company = params[:type_of_company]
    @consignment_type = params[:consignment_type]
    @shipper = Company.find_by_id(params[:shipper_id])

    if customer?
      is_primary = case @type_of_company
                   when "Consignor" then true
                   when "Consignee" then false
                   else
                    true
                   end

      if @type_of_company.present?
        query = CompanyRelationship.eager_load(:customer).where('vendor_id = ? ', current_company.id)
      else
         query = CompanyRelationship.eager_load(:customer).where('vendor_id = ? AND is_primary_customer = ?', current_company.id, is_primary)
      end

      query = query.where("companies.name like ?", "%#{@partner_name}%") if @partner_name.present?
      query = query.where("companies.code = ?", @partner_code) if @partner_code.present?

      query = query.joins(customer: :facilities).where(facilities: {gst_no: @gst_number}) if @gst_number.present?
      query = query.joins(customer: :facilities).where(facilities: {tin: @pan_number}) if @pan_number.present?

      company_relationships = query.where('companies.state in (?)', [Company::CREATED_STATE,Company::ACTIVE_STATE,"suspended"])
    end

    @partners =  company_relationships.map { |r| r.customer }

    if @partners.present?
       @partners.each do |partner|
            @facilities = partner&.facilities.compact.flatten.uniq
            @facilities = @facilities.select { |f| current_user.facility_ids.include?(f.inventory_facility_id) }

            @facility = @facilities.select { |f| f.gst_no == @gst_number }.first if @gst_number.present?
            @facility = @facilities.select { |f| f.tin == @pan_number }.first if @pan_number.present?

            is_primary_customer = @shipper.present? ? (@shipper.customer?(partner.id).to_s == "true" ? "Yes" : "No") : "No"

         if @facility.present?
          @companies << {:company_id => partner.id, :name => partner.name, :code => partner&.code,  :facility_id => @facility&.id, :facility_name => @facility.name, :facility_code => @facility&.code, :city => @facility.city, :state => @facility.state, :gst_no => @facility.gst_no, :pan_no => @facility.tin, :is_primary_customer => is_primary_customer} 
         else
           if @facilities.present?
              sub_fac = @facilities.first
              @companies << {:company_id => partner.id, :name => partner.name, :code => partner&.code,  :facility_id =>sub_fac.id, :facility_name => sub_fac.name, :facility_code => sub_fac.code,  :city => sub_fac.city, :state => sub_fac.state, :gst_no => sub_fac.gst_no, :pan_no => sub_fac.tin, :legal_entity_name => partner.legal_entity_name, :is_primary_customer => is_primary_customer}
           else
              @companies << {:company_id => partner.id, :name => partner.name, :code => partner&.code, :is_primary_customer => is_primary_customer}
           end 
         end
       end
    end
    render json: {partners: @companies}
  end

  def create_new_company
    respond_to do |format|
      input_params   = (vendor? ? params[:service_provider] : params[:shipper]) if params.present?
      input_params[:facilities_attributes].each do |key, values|
        values[:created_for] = vendor? ? "vendor" : (input_params[:vendor_relationships_attributes].present? && input_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false" ? "secondary_customer" : "primary_customer")
      end
      if input_params.present?
        begin
          Company.transaction do
            @partner = vendor? ? ServiceProvider.new(input_params) : Shipper.new(input_params)
            @facility = @partner.facilities[0]
            @facility_user = @facility.facility_users[0]
            @facility_primary_user=@facility_user.user
            # start create multiple groups
            parent_company_id = params.dig('service_provider', 'parent_company')
            service_provider_company_group_ids = params.dig('service_provider', 'company_group_ids')&.reject(&:blank?) #params["service_provider"]["company_group_ids"].reject(&:blank?)
            existing_groups = CompanyGroupCompany.where(
              parent_id: parent_company_id.to_i,
              company_id: params[:id].to_i
            ).pluck(:company_group_id)

            # Collect unique group_ids to avoid multiple updates for the same group_id
            unique_group_ids = service_provider_company_group_ids&.uniq

            # Identify group_ids to delete
            groups_to_delete = existing_groups - (unique_group_ids&.map(&:to_i) || [])

            # Delete records with group_ids to delete
            CompanyGroupCompany.where(
              parent_id: parent_company_id.to_i,
              company_id: params[:id].to_i,
              company_group_id: groups_to_delete
            ).destroy_all

            # Iterate over the unique group_ids
            unique_group_ids&.each do |group_id|
              company_group_company = CompanyGroupCompany.where(
                company_group_id: group_id.to_i,
                parent_id: parent_company_id.to_i,
                company_id: params[:id].to_i
              ).first_or_initialize

              # Update any additional attributes if needed
              # company_group_company.some_attribute = some_value

              # Save the record
              company_group_company.save
            end
            #end multiple group create
            @partner.save!

            @partner.approve! if vendor? && @partner.created?
            @current_user.update_facility_as_subscribed(@facility.id)

            format.html {redirect_to edit_partner_path(@partner, :partner => @partner_type, :facility => @facility)}
            format.js 
          end
        rescue Exception => e
          error_message = e.message

          @partner = @partner || (vendor? ? ServiceProvider.new : Shipper.new)
          @facility = @facility || @partner.build_primary_facility
          @facility_user = @facility_user || @facility.facility_users.build
          @facility_primary_user = @facility_primary_user|| @facility_user.build_user
          @partner.code = nil
          @partner.system_generated_code =nil

          error_message = error_message.present? ? error_message : "Company could not be created, please enter all the mandatory fields"
          format.html { flash.now[:error] = error_message; render :action => "new", :partner => @partner_type }
          format.js do
            render_to_facebox :template => "/partners/partners/advanced_search", :msg => error_message, :partner => @partner_type 
          end
         end
      else
        format.html { render :action => "new", :partner => @partner_type }
        format.js do
          render_to_facebox :template => "/partners/partners/create_new_company", :partner => @partner_type
        end
      end
    end
  end

  def create_new_branch
    respond_to do |format|
        @partner = Company.find_by_id(params[:facility][:parent_company]) 
        if @partner.present?
           begin
            Facility.transaction do
              @facility = @partner.facilities.new(params[:facility])
              @facility.save

              @current_user.update_facility_as_subscribed(@facility)
              format.html {redirect_to edit_partner_path(@partner, :partner => @partner_type, :type_of_company =>params[:type_of_company], :facility => @facility )}
              format.js 
            end
          rescue Exception => e
            error_message = e.message
            format.html { flash.now[:error] = error_message; render :action => "new", :partner => @partner_type }
            format.js do
              render_to_facebox :template => "/partners/partners/advanced_search", :msg => error_message 
            end
          end
        else
          format.html { flash.now[:error] = error_message; render :action => "new", :partner => @partner_type }
          format.js do
            render_to_facebox :template => "/partners/partners/create_new_branch", :msg => error_message, :partner => @partner_type 
          end
        end
    end
  end

  def get_company_details
    company_id = params[:company_id] if params[:company_id].present?

    if company_id.present?
      company = Company.find_by_id(company_id)
      render json: {company_name: company.name.to_s + " (" + company.code.to_s + ")", company_id: company.id, legal_entity_name: company.legal_entity_name, legal_entity_type: company.legal_entity_type}
    else
      render json: false
    end
  end

  def get_facility_details
    facility_id = params[:facility_id] if params[:facility_id].present?

    if facility_id.present?
      facility = Facility.find_by_id(facility_id)
      customer_ids = current_company.customer_ids
      @data_attrs = facility.autocomplete_data(customer_ids.include?(facility.company_id))
      render json: {data: @data_attrs}
    else
      render json: false
    end
  end

  protected

  def set_partner
    disallow_if_partner_is_shipx_primary_customer(params[:id])
    @partner = @current_company.customers.find_by_id(params[:id]) || @current_company.vendors.find_by_id(params[:id]) unless params[:id].blank?
    @partner = @current_company.hub_companies.find_by_id(params[:id]) if @partner.blank? && @current_company.shipx_customer?
    @partner = @current_company if @current_company.id == params[:id].to_i && @partners.blank?

    if @partner.blank?
      flash[:notice] = "You don't have permission to view that page"
      redirect_to partners_path(:partner => @partner_type)
    end
  end

  def set_company_relation
   if params[:id].present? && @current_company.present?
    @cr = case
          when customer? then @current_company.customer_relationships.find_by_customer_id(params[:id])
          when hub_view? && @current_company.shipx_customer? then @current_company.hub_company_relationships.find_by_hub_company_id(params[:id])
          else @current_company.vendor_relationships.find_by_vendor_id(params[:id])
          end
    end
  end

  def set_company_relation_both
    if hub_company?
    @cr = @current_company.hub_company_relationships.find_by_hub_company_id(params[:id])  if params[:id].present? && @current_company.shipx_customer?
    else
    (@cr = customer? ? @current_company.customer_relationships.find_by_customer_id(params[:id]) : @current_company.vendor_relationships.find_by_vendor_id(params[:id])) if params[:id].present? && @current_company.present?
    (@cr1 = customer? ? CompanyRelationship.where(customer_id: params[:id]).where('vendor_id != ?', @cr.vendor_id).last : CompanyRelationship.where(vendor_id: params[:id]).where('customer_id != ?', params[:id]).last) if params[:id].present? && @cr.present?
    end
  end

  def filter_partners
    if vendor?
      current_company.vendors
    end
  end

  def check_vendor_privilege
    if params[:entity].present?
      has_privilege?(:manage_vendors) ? [:can_manage_vendor_facilities, :manage_vendors] : [:can_manage_vendor_facilities]
    else
      [:manage_vendors]
    end
  end

end
