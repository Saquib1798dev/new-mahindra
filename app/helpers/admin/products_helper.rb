module Admin::ProductsHelper
  def dimensions(product)
    if product.length.present?
      "#{product.length} x #{product.width} x #{product.height} #{product.uom}"
    end
  end
end
