class Integration::CodesController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  #ssl_required  :list

  def list
    category = params[:category].try(:presence) || params[:code].try(:[], :category).try(:strip)
    raise APIError.new(message: "Invalid category", status: APIError::RecordInvalid, code: "API00030") unless category.present? && CATEGORY_CODES_LIST.include?(category)
    categories = CategoryCode.where(category: category, company_id: [Company.find_by_id(current_company.id).try(:shipx_customer).try(:id), nil, ""])
    respond_to do |format|
      format.xml  { render xml: categories.to_xml(only: [:category], methods: [:name, :description, :id], root: :codes)}
      format.json { render json: {codes: categories.as_json(only: [:category], methods: [:name, :description, :id]).map(&:values).flatten}.as_json }
    end
  end
end
