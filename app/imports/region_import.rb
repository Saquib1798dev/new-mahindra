class RegionImport < BaseImport

  FIELDS = { 'region_name'                    => {:mandatory=> true},
             'pincode'                        => {title: 'pin', modifier: proc{|i,v| i.sanitize_xlsx_str(v)}},
             'city'                           => {},
             'state'                          => {},
             'reference'                      => {},
             'delete'                         => {:mandatory=> true}
           }
  CONFIG = { model: Region,
             type: :master,
             custom_update_action:  :region_detail_action
           }

  def region_detail_action(primary_hash, data_object, live_run)
    values = data_object[:header]
    region = get_region(values['region_name'])
    if region.present?
      region.region_detail_import_action(values)
    else
      raise APIError.new(message: "Region not found, Please create It", status: APIError::RecordInvalid)
    end
  end

  def get_region(region_name)
    creator_company.regions.find_by_name(region_name) if creator_company.present?
  end

end
