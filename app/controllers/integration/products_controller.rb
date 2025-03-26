class Integration::ProductsController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  #ssl_required :create, :detail, :delete
  before_filter :only => [:manage, :delete ] {|c| c.api_authorize_filter(:execute_product_manage_apis) }
  before_filter :only => [:detail] {|c| c.api_authorize_filter([:execute_product_view_apis, :execute_product_manage_apis]) }

  def listing_product
    begin
      @company = current_user.try(:employed_by)
      Rails.logger.info("Kuber2 listing_product company: #{@company.inspect}")

      if @company.nil?
        render json: { status: "error", message: "Company not found" }, status: :not_found and return
      end

      product_params = params.with_indifferent_access
      if product_params[:shipper_id].present?
        @shipper = Shipper.find_by(id: product_params[:shipper_id])
        unless @shipper
          render json: { status: "error", message: "Shipper not found" }, status: :not_found and return
        end
        @products = @shipper.products.where(:active => true).order(:id)
      else
        @products = @company.products.where(:active => true).order(:id)
      end
        render json: { status: "success", data: @products }, status: :ok
      rescue ActiveRecord::RecordNotFound => e
        render json: { status: "error", message: e.message }, status: :not_found
      rescue StandardError => e
        render json: { status: "error", message: "An error occurred: #{e.message}" }, status: :internal_server_error
      end
  end

  def manage
    shipper_id = params[:product].present? && params[:product][:shipper_id].present? ? params[:product].delete(:shipper_id) : nil
    
    current_company = @current_user.employed_by

    shipper_id = check_shippers_with_code(current_company,params[:product][:shipper_company_code]).last.try(:id) if shipper_id.blank? && params[:product][:shipper_company_code].present?
    
    
    if shipper_id.present?
      if current_company.relationship_company?(shipper_id) || current_company.id == shipper_id
        shipper = Company.find_by_id(shipper_id)
      else
        raise ActiveRecord::RecordNotFound, "Couldn't find vendor/customer with ID=#{shipper_id}"
      end
    else
      shipper = current_company
    end
    if shipper.blank?
      raise ActiveRecord::RecordInvalid, "Couldn't find appropriate company"
    end
    product = Product.find_by_name_and_shipper_id(params['product']['name'], shipper_id)
    if product.present?
      product.update_attributes!(params[:product].except(:shipper_company_code, :shipper_id))
    else
      product = shipper.products.build(params[:product].except(:shipper_company_code, :shipper_id))
    end
    product.save!

    render_response(product.to_xml)
  end

  def check_shippers_with_code(current_company,shipper_code)
    shippers = current_company.customers.where(code: shipper_code)

    if shippers.count > 1
      raise APIError.new(message: "Unable to Create or Update Product for this code: #{shipper_code}", status: APIError::RecordInvalid, code: "API00041")
    elsif shippers.count == 0
      raise APIError.new(message: "Can't find the shipper for this code: #{shipper_code}", status: APIError::RecordInvalid, code: "API00041")
    end
    shippers
  end

  def detail
    product = @current_user.find_product(params[:id])
    raise ActiveRecord::RecordNotFound, "Couldn't find product with ID=#{params[:id]}" unless product
    render_response(product.to_xml)
  end

  def delete
    product = @current_user.find_product(params[:id])
    raise ActiveRecord::RecordNotFound, "Couldn't find product with ID=#{params[:id]}" unless product
    raise ActiveRecord::RecordInvalid, "Couldn't delete the product with ID=#{params[:id]}" unless product.destroy
    render_response(product.to_xml)
  end

end