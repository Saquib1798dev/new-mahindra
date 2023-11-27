class ProductImport < BaseImport
  FIELDS = { 'name'                => {:title=>'product_name', :mandatory=>true,:primary=>true},
             'description'         => {:title=>'description',:mandatory=>false, :primary=>false},
             'length'              => {:title=>'length'},
             'width'               => {:title=>'breadth'},
             'height'              => {:title=>'height'},
             'uom'                 => {:title=>'dimension_uom', :modifier=>proc{|x,f,v| (f||"").downcase}},
             'unit_weight'         => {:title=>'weight'},
             'unit_weight_measure' => {:title=>'weight_uom', :modifier=>proc{|x,f,v| (f||"").capitalize}},
             'unit_type'           => {:title=>'unit_type', :modifier=>proc{|x,f,v| (f||"").titleize}},
             'shipper_id'          => {:modifier=>proc{|x,f,v| x.shipper_id}, :primary=>true},
             'notes'               => {:title=>'notes'},
             'master_pack_quantity'=> {:title=>'master_pack_quantity', :type => Integer},
             'product_category_id' => {title: 'product_category', modifier: proc{|i,x,v| i.product_category_id(x)} },
#            'notes'               => {:modifier=>proc{|x,f,v| "product #{v['name']} created by #{User.find(f.creator_id).login}"} },
           }
  CONFIG = { model: Product, type: :master, dbaction: :create_or_update }

  def product_category_id(name)
    return nil if name.blank?
    CategoryCode.code_objects_for(PRODUCT, creator_company.try(:id)).detect{|cc| cc.name.upcase == name.upcase }.try(:id).to_i
  end
end
