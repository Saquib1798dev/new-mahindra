class SupplementaryServicesConfig extends React.Component {
  constructor(props) {
    
    super(props);
    var showVendorFields = !this.props.is_vendor ;
    var showCustomerFields = !this.props.is_customer;
    var showEffectiveDatesField = !(this.props.is_vendor || this.props.is_customer)
    var showDisableField = !(this.props.is_customer);
    this.state = {
      requests: {services_request : { url: "/uiapi/supplementary_services/get_supplementary_services?company_id=".concat(this.props.company_id).concat("&service_provider_id=").concat(this.props.service_provider_id).concat("&is_vendor=").concat(this.props.is_vendor).concat("&is_customer=").concat(this.props.is_customer).concat("&partner_id=").concat(this.props.partner_id) }},
      
      tab: "services",
      view: "list",
      showToast:false,
      toastMessage: ' ',
      serviceTableVars: [{table_header: "Name", api_field:"name", show_field:true}, 
                         {table_header: "Service Category", api_field:"service_category", show_field:true},
                         {table_header: "Provided to Customer", api_field:"provided_to_customer",  bool: true, customer_field: true, show_customer_field: showCustomerFields},
                         {table_header: "Provided By Vendor", api_field:"provided_by_vendor",  bool: true, vendor_field:true, show_vendor_field: showVendorFields},
                         {table_header: "Billed to Customer", api_field:"billed_to_customer",  bool: true, customer_field:true, show_customer_field: showCustomerFields},
                         {table_header: "Billed by Vendor", api_field:"billed_by_vendor",  bool: true, vendor_field: true, show_vendor_field: showVendorFields},
                         {table_header: "Effective Dates Mandatory?", api_field:"applicable_date_mandatory", bool:true, show_field: showEffectiveDatesField},
                         {table_header: "Inter Branch Service", api_field:"is_inter_branch", bool:true, show_field: showEffectiveDatesField},
                         {table_header: "Complete on Create", api_field:"complete_on_create", bool:true, show_field: showVendorFields},
                         {table_header: "Credit/Debit Note Service", api_field:"is_credit_debit_note_service", bool:true, show_field: true},
                         {table_header: "Disabled?", api_field:"is_disabled", bool:true, show_field: showDisableField},
                         {table_header: "Actions", show_field:true }
                         ],

      showBackButtonForPartner: (this.props.is_vendor ==true) || (this.props.is_customer ==true)

    }

  }

  onRequestMount(resp, requestHadError)
  {
    if(!requestHadError)
    {
      let services = resp.services_request.response;
      let subscribedServicesList = [];
      let unsubscribedServicesList = [];
      let disabledServicesList = [];
      let api_field;
      let api_field_value;
      services.map((service, index) => {
        (service.subscribed!=null && service.subscribed == true ) ? ( service.is_disabled!=null && !service.is_disabled ? (subscribedServicesList.push({
                          name: service.name,
                          service_category: service.service_category,
                          provided_by_vendor: service.provided_by_vendor,
                          provided_to_customer: service.provided_to_customer,
                          default_tds_percentage_id: service.default_tds_percentage_id,
                          billed_by_vendor: service.billed_by_vendor,
                          billed_to_customer: service.billed_to_customer,
                          applicable_date_mandatory: service.applicable_date_mandatory,
                          label_for_ref_1: service.label_for_ref_1,
                          label_for_ref_2: service.label_for_ref_2,
                          label_for_ref_3: service.label_for_ref_3,
                          label_for_ref_4: service.label_for_ref_4,
                          label_for_ref_5: service.label_for_ref_5,
                          subscribed: service.subscribed,
                          service_id: service.service_id,
                          service_options: service.service_options,
                          id: service.id,
                          is_disabled: service.is_disabled,
                          complete_on_create: service.complete_on_create,
                          is_inter_branch: service.is_inter_branch,
                          is_credit_debit_note_service: service.is_credit_debit_note_service
                        })) : (disabledServicesList.push({
                          name: service.name,
                          service_category: service.service_category,
                          provided_by_vendor: service.provided_by_vendor,
                          provided_to_customer: service.provided_to_customer,
                          default_tds_percentage_id: service.default_tds_percentage_id,
                          billed_by_vendor: service.billed_by_vendor,
                          billed_to_customer: service.billed_to_customer,
                          applicable_date_mandatory: service.applicable_date_mandatory,
                          label_for_ref_1: service.label_for_ref_1,
                          label_for_ref_2: service.label_for_ref_2,
                          label_for_ref_3: service.label_for_ref_3,
                          label_for_ref_4: service.label_for_ref_4,
                          label_for_ref_5: service.label_for_ref_5,
                          subscribed: service.subscribed,
                          service_id: service.service_id,
                          service_options: service.service_options,
                          id: service.id,
                          is_disabled: service.is_disabled,
                          complete_on_create: service.complete_on_create,
                          is_inter_branch: service.is_inter_branch,
                          is_credit_debit_note_service: service.is_credit_debit_note_service
                        })))
        : (unsubscribedServicesList.push({
                          name: service.name,
                          service_category: service.service_category,
                          provided_by_vendor: service.provided_by_vendor,
                          provided_to_customer: service.provided_to_customer,
                          default_tds_percentage_id: service.default_tds_percentage_id,
                          billed_by_vendor: service.billed_by_vendor,
                          billed_to_customer: service.billed_to_customer,
                          applicable_date_mandatory: service.applicable_date_mandatory,
                          label_for_ref_1: service.label_for_ref_1,
                          label_for_ref_2: service.label_for_ref_2,
                          label_for_ref_3: service.label_for_ref_3,
                          label_for_ref_4: service.label_for_ref_4,
                          label_for_ref_5: service.label_for_ref_5,
                          subscribed: service.subscribed,
                          service_id: service.service_id,
                          service_options: service.service_options,
                          id: service.id,
                          is_disabled: service.is_disabled,
                          complete_on_create: service.complete_on_create,
                          is_inter_branch: service.is_inter_branch,
                          is_credit_debit_note_service: service.is_credit_debit_note_service
                        }))
        
      });
      this.setState({services: subscribedServicesList});
      this.setState({disabledServices: disabledServicesList});
      this.setState({unsubscribedServices: unsubscribedServicesList});
    }
  }

  onActionButtonClick(service, action){
    event.preventDefault();
    
    if(action == "createServiceItems")
    {
      this.props.onServiceItemClicked(service, action);
    }
    else{
    this.setState(
        {
          view: action,
          selectedService: service,
          showAlert: true,
       }
    );
  }
    
  }
  onBackButtonPressed(e){
    this.setState({
      view: "list",
      showAlert: false
    });

  }

  onCloseToast(){
    this.setState({showToast:false, toastMessage:'', view: "list"});
  }
  handleShowToast(message)
  {
    this.setState({showToast:true, toastMessage:message});
  }
  
  onBackButtonPressedForPartner(e){
    e.preventDefault();
    window.location = this.props.previous_page; //this is a hack, i am not sure how to handle this case in a react way, this is plain JS
  }

  render(){
    const DeletePermissions = "manage_supplementary_services";
    const ManagePermissions = "manage_supplementary_services";
    return (
      <React.Fragment>
        {this.state.view == "list" ? (
          <FetchAndRender requests={this.state.requests} onMount={(resp, requestHadError)=>this.onRequestMount(resp, requestHadError)} >
            {({responses, requestHadError}) => (
              <React.Fragment>
                {requestHadError ? (
                  <div> 
                  {
                      Object.keys(responses).map(k => (
                      responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                    ))
                  } 
                  </div> 
                ) : (
                 
                    <div>
                      <ServicesInfo showBackButton={this.state.showBackButtonForPartner} display_name={this.props.display_name} onBackButtonPressed={(e)=>this.onBackButtonPressedForPartner(e)} />
                      <br/>
                      { this.state.services.length > 0 ? ( <div>
                          <h5>Subscribed Services</h5>
                          <ServicesTable deletePermissions={DeletePermissions} managePermissions={ManagePermissions}
                          is_vendor={this.props.is_vendor} is_shipx_customer={this.props.is_shipx_customer}
                          is_customer={this.props.is_customer} 
                          tableVars = {this.state.serviceTableVars} services = {this.state.services} 
                          onActionButtonClick ={(selectedService, action) =>this.onActionButtonClick(selectedService, action)} /> 
                        </div>) 
                      : null }
                      {this.state.disabledServices.length > 0 ? (<div>
                          <br/>
                          <h5>Disabled Services</h5>
                          <ServicesTable deletePermissions={DeletePermissions} managePermissions={ManagePermissions}
                          is_vendor={this.props.is_vendor} is_shipx_customer={this.props.is_shipx_customer}
                          is_customer={this.props.is_customer} 
                          tableVars = {this.state.serviceTableVars} services = {this.state.disabledServices} 
                          onActionButtonClick ={(selectedService, action) =>this.onActionButtonClick(selectedService, action)} /> 
                        </div>)
                      : null }
                      {
                        this.state.unsubscribedServices.length > 0 ?(<div>
                          <br/>
                          <h5>Available Services</h5>
                          <ServicesTable deletePermissions={DeletePermissions} managePermissions={ManagePermissions}
                          is_vendor={this.props.is_vendor} is_shipx_customer={this.props.is_shipx_customer}
                          is_customer={this.props.is_customer} 
                          tableVars = {this.state.serviceTableVars} services = {this.state.unsubscribedServices} 
                          onActionButtonClick ={(selectedService, action) =>this.onActionButtonClick(selectedService, action)} /> 
                        </div>)
                      : null }
                        
                    </div>

                )}
              </React.Fragment>

            )}
          </FetchAndRender>
        ) : null }
        {
          this.state.view == "edit"? ( 
            

            (this.state.selectedService.service_options!=null) ? 
              (
                <div>
                <ServicesInfo showBackButton={false} 
                display_name={this.props.display_name} 
                onBackButtonPressed={(e)=>this.onBackButtonPressedForPartner(e)} />
                <SupplementaryServicesForm is_vendor={this.props.is_vendor} 
                is_customer={this.props.is_customer} id = {this.state.selectedService.id} 
                selectedService= {this.state.selectedService} company_id={this.props.company_id}
                service_provider_id={this.props.service_provider_id}
                onToastMessageChange={(message)=>this.props.onToastMessageChange(message)} 
                view={this.state.view} 
                partner_id={this.props.partner_id}
                onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/> 
                </div>
            ):(
              this.state.showToast ? (<SXToast message="This service does not have a service option defined. Please contact admin." show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>): null
            )
            ) : null
        }
        {
          this.state.view == "subscribe"?(
            
            (this.state.selectedService.service_options!=null)?(
              <div>
              <ServicesInfo showBackButton={false}
               display_name={this.props.display_name}
               onBackButtonPressed={(e)=>this.onBackButtonPressedForPartner(e)} />
            <SupplementaryServicesForm is_vendor = {this.props.is_vendor} 
              is_customer={this.props.is_customer} company_id={this.props.company_id} 
              selectedService= {this.state.selectedService} view={this.state.view} 
              service_provider_id={this.props.service_provider_id}
              partner_id={this.props.partner_id}
              onToastMessageChange={(message)=>this.props.onToastMessageChange(message)} 
              onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/> 
            </div>
            ):(
              this.state.showToast? (<SXToast message="This service does not have a service option defined. Please contact admin." show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>) : null
            )):null
        }
        {
          this.state.view == "edit_charges"?
          (<SupplementaryServicesSubscribedChargesForm selected_service_id = {this.state.selectedService.id} 
                                             selected_service_name = {this.state.selectedService.name} 
                                             company_id={this.props.company_id}/>
          ):null
        }
        
        
      </React.Fragment> 
    );

  }
}

SupplementaryServicesConfig.propTypes = {
  company_id: PropTypes.number.isRequired
 
}

const ServicesTable = (props) => {
  var showServiceItemsButtton;
  var showChargesButton;
  if(props.is_shipx_customer){
      if(props.is_customer && props.is_customer == true || props.is_vendor && props.is_vendor == true || props.is_shipx_customer && !props.is_shipx_customer)
      {  
        showServiceItemsButton = false;
        showChargesButton = false;
      }
      else{
        showServiceItemsButton = true;
        showChargesButton = true;
      }
    
  }
  else{
    showServiceItemsButton = false;
    showChargesButton = false;
  }
 
   return (
    <React.Fragment>
      <SXTable hover>
        <ServicesTableHeader actionCentered={showChargesButton} tableVars = {props.tableVars} />
        <ServicesTableRows  deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} tableVars = {props.tableVars} services = {props.services} showServiceItemsButtton ={showServiceItemsButton} showChargesButton = {showChargesButton} onActionButtonClick={(selectedService, action)=>props.onActionButtonClick(selectedService, action)}/>
      </SXTable>
    </React.Fragment>
  );
}

const ServicesTableHeader = (props) => {
  return (
    <thead>
      <tr>
        {
          props.tableVars.map((tableVar) => (
            (tableVar.vendor_field)?
             (
              (tableVar.show_vendor_field)? (<th key={tableVar.table_header} >{tableVar.table_header}</th>): null
              ) 
            : ( (tableVar.customer_field ? (tableVar.show_customer_field ? (<th key={tableVar.table_header} >{tableVar.table_header}</th>) :null): (tableVar.show_field? (<th key={tableVar.table_header} className={props.actionCentered && tableVar.table_header == "Actions"? "text-center": null}>{tableVar.table_header}</th>):null))
               
              )
            ) )
        }
      </tr>
    </thead>
  );
}

const ServicesTableRows = (props) => {

  return <tbody>{props.services.map(serviceObj => (<ServicesTableRow deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} key={serviceObj.service_id} service={serviceObj} showServiceItemsButtton={props.showServiceItemsButtton} showChargesButton={props.showChargesButton} tableVars = {props.tableVars} id ={serviceObj.service_id} onActionButtonClick={(selectedService, action)=>props.onActionButtonClick(selectedService, action)} />))}</tbody>;
}

const ServicesTableRow = (props) => {
  
   return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          tableVar.vendor_field ? 
          (tableVar.show_vendor_field? 
            (<td key={tableVar.table_header}>
            {
              tableVar.bool? ( 
                props.service[tableVar.api_field] ? (<i className="fa fa-check tipsy_tag" style={{"color": "green"}}></i>):( null )
                ) :
                (tableVar.table_header == "Actions"? 
                  ((props.service["subscribed"]) ? (<AddActionButtons deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} showDeleteButton={false} showEditButton={true} showChargesButton={props.showChargesButton} showServiceItemsButton={props.showServiceItemsButtton} selectedRow= {props.service} id ={props.id} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)}/>) 
                    : (<AddActionButtons deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} showSubscribeButton={true} selectedRow= {props.service} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)} />))
                  :(props.service[tableVar.api_field])
                 )
          }
          </td> ) : null
          ): 
          (tableVar.customer_field ? 
            (tableVar.show_customer_field? 
             (<td key={tableVar.table_header}>
              {
                tableVar.bool ? ( 
                 props.service[tableVar.api_field] ? (<i className="fa fa-check tipsy_tag" style={{"color": "green"}}></i>):( null )
                 ) :
                  (tableVar.table_header == "Actions"? 
                    ((props.service["subscribed"]) ? (<AddActionButtons deletePermissions={props.deletePermissions} showDeleteButton={false} showEditButton={true} showChargesButton={props.service.is_disabled ? false : props.showChargesButton} showServiceItemsButton={props.service.is_disabled ? false : props.showServiceItemsButtton} selectedRow= {props.service} id ={props.id} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)}/>) 
                      : (<AddActionButtons deletePermissions={props.deletePermissions} showSubscribeButton={true} selectedRow= {props.service} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)} />))
                   :( props.service[tableVar.api_field])
            
                  )
          }
          </td> ) : null ) :
            (tableVar.show_field?
          ( <td key={tableVar.table_header}>
            {
              tableVar.bool ? ( 
                props.service[tableVar.api_field] ? (<i className="fa fa-check tipsy_tag" style={{"color": "green"}}></i>):( null )
                ) :
                (tableVar.table_header == "Actions"? 
                  ((props.service["subscribed"]) ? (<AddActionButtons deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} showDeleteButton={false} showChargesButton={props.service.is_disabled ? false : props.showChargesButton} showEditButton={true} showServiceItemsButton={props.service.is_disabled ? false : props.showServiceItemsButtton} selectedRow= {props.service} id ={props.id} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)}/>) 
                    : (<AddActionButtons deletePermissions={props.deletePermissions} managePermissions={props.managePermissions} showSubscribeButton={true} selectedRow= {props.service} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)} />))
                  :(props.service[tableVar.api_field])
            
            )
          }
          </td> ) :null)
        )
      ))}
    </tr>
  );
}

