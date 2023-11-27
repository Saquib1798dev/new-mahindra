class Mobile2::AutoCompletesController < Mobile2::Mobile2Controller
  layout 'mobile2'

  def vehicles
    if params[:term].present? && params[:term].size > 3
      @vehicles = current_user.leased_vehicles.joins(:vehicle).where("vehicles.registration_number like '%#{Vehicle.sanitize(params[:term])}'").map(&:vehicle)
      @vehicles = [Vehicle.find_by_registration_number(Vehicle.sanitize(params[:term]))] if @vehicles.blank? && params[:term].size > 5
      if @vehicles.compact.uniq.present?
        render json: @vehicles.compact.uniq.map{ |vehicle| vehicle.autocomplete_data }
      else
        render nothing: true, status: 200
      end
    else
      render nothing: true, status: 200
    end    
  end
  
  def consignment_product_name
    product_name = params[:term].presence
    consignor_company_id = Facility.find(params[:consignor_address_id]).id
    consignee_company_id = Facility.find(params[:consignee_address_id]).id
    consignor_company = get_company(consignor_company_id, params[:consignor_address_id])
    consignee_company = get_company(consignee_company_id, params[:consignee_address_id])
    shipper   = get_company(params[:shipper_id], nil)
    companies = [consignor_company, consignee_company, shipper].compact.presence || [current_company, Company.transtech]
    # product_lookup([consignor_company, consignee_company, current_company], product_name)
    product_lookup(companies, product_name, [current_company, Company.transtech])
  end

  private

    def get_company(company_id, facility_id)
      (company_id.presence && Company.find_by_id(company_id)) ||
          (facility_id.presence && Facility.find_by_id(facility_id).try(:company))
    end

    def product_lookup(companies, product_name, alternate_companies=[])
      companies = companies.compact.uniq.presence
      if companies && product_name && product_name.length > 2
        products = Product.find_products_like(companies, product_name)
        products = Product.find_products_like(alternate_companies, product_name) if products.blank? && alternate_companies.present?
        
        render json: products.map { |p| p.autocomplete_data(current_company.id) }
      else
        render nothing: true, status: 200
      end
    end

end
