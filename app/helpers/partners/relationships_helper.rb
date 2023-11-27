module Partners::RelationshipsHelper
  def setup_company_relationship(partner)
    if partner && @company_relationship.blank?
      # vendor? ? @sp.vendor_relationships.build : @sp.customer_relationships.build
      is_primary_customer = (@customer_type == SECONDARY) ? false : true
      @company_relationship = vendor? ? partner.customer_relationships.build(:customer_id => @current_company.id) :
                partner.vendor_relationships.build(:vendor_id     => @current_company.id, :is_primary_customer => is_primary_customer)
      #if vendor?
      #  CompanyRelationship.new(:customer_id => current_company.id, :vendor_id => partner.id)
      #else
      #  CompanyRelationship.new(:customer_id => partner.id, :vendor_id => current_company.id)
      #end
    end
  end

  def relationship_name
    vendor? ? "#{CUSTOMER}_relationships".to_sym : "#{VENDOR}_relationships".to_sym
  end

  def readable_partner_type
    if current_company_is_a_service_provider?
      @partner.is_a?(HubCompany) ? "Hub_Company" : @partner_type.try(:capitalize) || 'Customer'
    else
      vendor? ? 'Transporter' : 'Company'
    end
  end

  def readable_vendor_name
    shipper? ? 'Transporter' : 'Vendor'
  end

  def company_type
    customer? ? 'shipper' : 'service_provider'
  end

end
