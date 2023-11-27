class DriverImport < BaseImport
  FIELDS = {  'mobile_number'          => {:title=>'mobile_number', :mandatory=>true,:primary=>true},
              'name'                   => {:title=>'name', :mandatory=>true},
              'license'                => {:title=>'license_number'},
              'licence_expiring_at'    => {:title=>'license_expiring_date'},
              'pan_number'             => {:title=>'pan_number'},
              'aadhar_number'          => {:title=>'aadhar_number'},
              'date_of_birth'          => {:title=>'date_of_birth', type: :string},
              # 'bank_name'              => {:title=>'bank_name'},
              # 'account_number'         => {:title=>'account_number'},
              # 'bank_branch'            => {:title=>'bank_branch'},
              'company_id'             => {:modifier=>proc{|i,x,v| i.creator_company_id}}
           }

 CONFIG = { model:                  Driver,
            type:                   :transaction,
            custom_update_action:   :create_or_update_driver
          }

  def create_or_update_driver(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    driver = Driver.where(mobile_number: attrs[:mobile_number]).first

    raise APIError.new(message: "Invalid Date of Birth", status: APIError::RecordInvalid) if attrs[:date_of_birth].present? && !attrs[:date_of_birth].to_s.is_date?

    if driver.present?
      driver.update_attributes!(attrs)
    else
      new_driver = Driver.new(attrs)
      new_driver.save!
      new_driver.subscribed_drivers.create(company_id: attrs[:company_id])
    end
  end

end
