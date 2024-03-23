class Pfizer
  def case_convert(params)
    lr = params[:lr]
    #return if lr.lr_contents.map(&:delivery_order_number).flatten.uniq.count > 0
    lr.contents.each do |lc|
      units = lc.units.to_f
      next if lc.product.master_pack_quantity.to_i == 0
      data = lc.additional_ref.try(:data).presence || {}
      next if data.try(:[],"actual_units").to_i > 0
      lc.update_attributes(units: (lc.product.master_pack_quantity.to_f > 0 ? (units / lc.product.master_pack_quantity.to_f) : lc.units).ceil)
      data["actual_units"] = units
      if lc.additional_ref.present?
        lc.additional_ref.update_attributes({data: data})
      else
        ref = lc.build_additional_ref({data: data})
        ref.save
      end
    end
  end
end
