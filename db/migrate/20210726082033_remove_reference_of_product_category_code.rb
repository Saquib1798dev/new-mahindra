class RemoveReferenceOfProductCategoryCode < ActiveRecord::Migration
  def up
    ct = CategoryCodeType.where(:category=>"Product", :managed_by_shipx_customer => true ).try(:last)
    ct.update_attributes(reference_1_desc: nil, reference_1_type: nil) if ct.present?
    CategoryCode.where(category: PRODUCT).where('company_id IS NOT NULL AND reference_1 NOT IN (?)', [""]).group_by(&:company_id).each do |company_id, ccs|
      add_config = AdditionalRefConfig.where(entity: "CategoryCode", name: "pt_tags", shipx_customer_id: company_id).select{|l| l.additional_attributes[:ref_type] == "Tags" && l.additional_attributes[:filters] == [{"key"=>"category", "oper"=>"equals", "value"=>"Product"}]}  
      if add_config.blank?
        additional_ref_config = {"company_id"=> company_id, "entity"=>"CategoryCode", "name"=>"pt_tags",
          "additional_attributes"=>{"ref_type"=>"Tags", "select_ref_category_code"=>nil, "filters"=>[{"key"=>"category", "oper"=>"equals", "value"=>"Product"}]}}.with_indifferent_access
        new_adc = AdditionalRefConfig.new(additional_ref_config)
        new_adc.shipx_customer_id = company_id
        new_adc.save
      end
      ccs.each do |cc|
        cc.update_attribute(:reference_1, nil)
        next unless cc.tags.present?
        company_ref = cc.company_ref(company_id)
        company_ref = cc.build_company_ref(company_id) unless company_ref.present?
        data = company_ref.data.presence || {}
        data["pt_tags"] = cc.tags.map(&:tag).join(', ')
        company_ref.save
      end
    end
    CategoryCode.where(category: PRODUCT).update_all(reference_1: nil)
  end

  def down
    ct = CategoryCodeType.where(:category=>"Product", :managed_by_shipx_customer => true ).try(:last)
    ct.update_attributes(reference_1_desc: "Tags", reference_1_type: "Tags") if ct.present?
  end
end
