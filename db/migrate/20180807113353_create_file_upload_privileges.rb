class CreateFileUploadPrivileges < ActiveRecord::Migration
  def up
    get_privilege_hash
    get_shipx_customer_ids
    if CompanyPrivilege.find_by_name_and_description("import_create_request", "Can upload Create Request").blank?
       @p_hash.map{|k,v| create_company_privilege(k,v)}
    end
  end

  def down
    get_privilege_hash
    @p_hash.map{|k,v| destroy_company_privilege(k)}
  end

  def get_privilege_hash
    @p_hash={"import_create_request"                       => "Can upload Create Request",
             "import_create_consignment"                   => "Can upload Create Consignement",
             "import_create_product"                       => "Can upload Create Product",
             "import_create_customer_or_facility"          => "Can upload Create Customer/Facility",
             "import_create_service_provider_or_facility"  => "Can upload Create Service Provider/Facility",
             "import_create_vehicle"                       => "Can upload Create Vehicle",
             "import_record_delivery"                      => "Can upload Record Delivery",
             "import_service_lane"                         => "Can upload Import Service Lane",
             "import_freight_charges"                      => "Can upload Import Freight Charges",
             "import_transit_update"                       => "Can upload Transit Update",
             "import_transit_day_revision"                 => "Can upload Transit Day Revision",
             "import_rating_rule_revision"                 => "Can upload Rating Rule Revision",
             "import_ct_task_upload"                       => "Can upload Control Tower task",
             "import_consolidate_consignment"              => "Can upload Consolidate Consignment",
             "import_assign_invoice"                       => "Can upload Assign Invoice",
             "import_consignment_event"                    => "Can upload Import Consignment Event",
             "import_revise_customer_charges"              => "Can upload Revise Customer charges",
             "import_revise_vendor_charges"                => "Can upload Revise Vendor charges",
             "import_pickup_request"                       => "Can upload Create Pickup Request",
             "import_reconciliation"                       => "Can upload Reconciliation"}
  end

  def create_company_privilege(p_name, p_desc)
    cp = CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification(p_name, p_desc, "File Uploads")
    @customer_ids.each do |c_id| 
      scp=SubscribedCompanyPrivilege.create(company_id: c_id, company_privilege_id: cp.try(:id))
      PrivilegeGroup.where(company_id: c_id).map{|pg| SubscribedPrivilege.create(privilege_id: cp.try(&:id), privilege_group_id: pg.try(:id)) }
    end
  end

  def destroy_company_privilege(p_name)
    CompanyPrivilege.find_by_name(p_name).try(&:destroy)
  end

  def get_shipx_customer_ids
    @customer_ids ||= ShipxCustomer.all.map(&:company_id)
  end
end
