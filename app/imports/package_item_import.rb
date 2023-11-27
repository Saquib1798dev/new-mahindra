class PackageItemImport < BaseImport
  FIELDS = { 'number'               => {title: 'LRNumber', mandatory: true},
             'service_provider_id'  => {title: 'ServiceProvider', modifier: proc{|i,x,v| i.get_service_provider_id(x)}},
             'label'                => {title: 'Label', type: :string, line: true, submodel: 'package_items'},
             'product_name'         => {title: 'ProductName', type: :string, line: true, submodel: 'package_items', :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x) unless x.blank? }}
            }

  CONFIG = { model:         Lr, 
             type:          :transaction, 
             custom_update_action: :create_packages_for_consignment
           }

  def create_packages_for_consignment(primary_hash, data_object, live_run)
    attrs        = data_object[:header].except(:missing_value_fields)
    lines        = data_object[:lines].map{|l| l.except(:missing_value_fields)}
    sp           = ServiceProvider.find_by_id(attrs['service_provider_id'])
    lr           = get_consignment_for_package(attrs['number'], sp)
    raise "Unable to identify LR" if lr.blank?
    generate_package_items_for(lr, lines)
  end

  def current_user
    return nil unless file_upload_user_id.present?
    @current_user ||= User.find_by_id(file_upload_user_id)
  end

  def current_company
    @current_company ||= current_user.try(:company)
  end

  def get_service_provider_id(sp_str)
    return nil unless current_company.present?
    sp_id = nil
    if sp_str.present?
       sps = ServiceProvider.where("id = ? OR code = ?", sp_str, sp_str).all.presence || Company.find_like(sp_str, VENDOR)
       sp_id = sps.detect{ |sp| sp.id == current_company.id }.try(:id) || sps.detect{ |sp| current_company.vendor_ids.include?(sp.id) }.try(:id)
    else
       sp = service_provider.presence || (current_company.is_a?(ServiceProvider) && current_company || nil)
       sp_id = sp.try(:id)
    end
    sp_id
  end

  def get_consignment_for_package(number, sp)
    return nil if number.blank? || sp.blank?
    lrs = sp.lrs.where(number: number).map(&:master_lr)
    lrs = lrs.select{ |lr| lr.shipper_id == shipper.id } if shipper.present?
    return lrs.size == 1 ? lrs.last : nil
  end

  def generate_package_items_for(lr, lines=[])
    package_attrs_arr = lines.each { |pkg| {"label" => pkg['label'], "product_name"=> pkg['product_name']}.with_indifferent_access }
    content_label_map = get_package_items_attrs(lr.display_lr_contents, package_attrs_arr)
    raise  "Invalid input!" if content_label_map.blank?
    generated_through = 'Import'
    PackageItem.transaction do
      content_label_map.each do |lr_content, barcodes|
        raise  "Could not determine product for #{barcodes.join(', ')}"  if lr_content.blank?
        _package_items = lr_content.package_items
        if (barcodes.size.to_i <= (lr_content.no_of_packages.to_i - _package_items.size.to_i))
          barcodes.each do |barcode|
            package_item = lr_content.package_items.create!(label: barcode, lr_id: lr.id, product_id: lr_content.product_id, 
                                                            shipper_id: lr.shipper_id, service_provider_id: lr.service_provider_id, 
                                                            provider_id: current_user.try(:company_id), generated_through: generated_through)
          end
        else
          raise "Barcode count mismatch with number of packages"
        end
      end
    end
  end

  def get_package_items_attrs(lr_contents, package_attrs_arr=[])
    _pkg_items = {}
    lr_contents.map{|lc| _pkg_items[lc] = []}
    
    unit_wise_lr_contents = lr_contents.map{|lc| (lc.no_of_packages - lc.package_items.size).times.map{|i| lc}}.flatten.compact

    package_attrs_arr.each_with_index do |_pkg_item_h, index|
      if _pkg_item_h['product_name'].present?
        lr_content = lr_contents.detect{|lc| [lc.product.try(:display_name), lc.product_name, lc.product.try(:name)].include?(_pkg_item_h['product_name'])}
        lr_content = lr_contents.detect{ |lc| _pkg_item_h['product_name'].try(:downcase).match(/(#{lc.product.try(:display_name).try(:downcase)})|(#{lc.product_name.try(:downcase)})|(#{lc.product.try(:name)})/)} if lr_content.blank?
      else
        lr_content = (lr_contents.size == 1 ? lr_contents.first : unit_wise_lr_contents.try(:[], index))
      end
      raise  "Unable to find product" if lr_content.blank?
      _pkg_items[lr_content] << _pkg_item_h['label']
    end
    _pkg_items
  end

end
