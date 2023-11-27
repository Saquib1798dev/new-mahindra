class SupplementaryServicesForm extends React.Component {

  constructor(props) {
    super(props);
    this.state = {
      requests : {},
      create_request:  {url: "/uiapi/supplementary_services/create_available_provided_supplementary_services?is_vendor=".concat(this.props.is_vendor).concat("&is_customer=").concat(this.props.is_customer).concat("&partner_id=").concat(this.props.partner_id), method:"POST" , body: null, id: "service_create_request"},
      update_request: {url: null, method:"PUT", body: null, id: "service_update_request"},
      requests: {form_request : { url: "/uiapi/supplementary_services/get_tds_percentage_list" }},
      tds_percentage_list: [],
      service: {
                  provided_to_customer:  true,
                  provided_by_vendor:  true,
                  billed_to_customer:  true,
                  billed_by_vendor:   true,
                  should_be_saved_in_db: true ,
                  service_id: this.props.selectedService.service_id,
                  label_for_ref_1: "",
                  label_for_ref_2: "",
                  label_for_ref_3: "",
                  label_for_ref_4: "",
                  label_for_ref_5: "",
                  applicable_date_mandatory: false,
                  default_tds_percentage_id: '',
                  complete_on_create: false,
                  is_inter_branch: false,
                  is_credit_debit_note_service: false
                },
      service_option:{
                  custom_name: this.props.view=="subscribe"? (this.props.selectedService.service_options.service_option.name) : (this.props.selectedService.service_options.provided_service_option.custom_name) ,
                  id: this.props.view=="subscribe"? (this.props.selectedService.service_options.service_option.id): (this.props.selectedService.service_options.provided_service_option.service_option_id),
                  is_disabled: this.props.view == "subscribe" ? false : (this.props.selectedService.service_options.provided_service_option.is_disabled)
                },
      toastMessage:'',
      showToast:false,
      boolean_fields: ['provided_by_vendor', 'provided_to_customer', 'billed_by_vendor', 
                        'billed_to_customer', 'applicable_date_mandatory', 
                        'is_disabled', 'complete_on_create', 'is_inter_branch',
                        'is_credit_debit_note_service']
      
    };
    if (this.props.id) {
      ['provided_to_customer', 'provided_by_vendor', 
      'billed_to_customer', 'billed_by_vendor', 
      'should_be_saved_in_db' , 'applicable_date_mandatory', 
      'complete_on_create', 'is_inter_branch', 'is_credit_debit_note_service'].forEach((item) => {
        this.state.service[item] = this.props.selectedService[item] || false;
      });
      ['label_for_ref_1', 'label_for_ref_2', 'label_for_ref_3', 'label_for_ref_4', 'label_for_ref_5','default_tds_percentage_id'].forEach((item) => {
        this.state.service[item] = this.props.selectedService[item] || '';
      });
    }

    this.state.service_category = this.props.selectedService.service_category;
        
    this.handleSubmit = this.handleSubmit.bind(this);
    this.childRef = React.createRef();
    this.focus = this.focus.bind(this);
    
  }
  
  focus(){
    window.scrollTo(0, 0);
  }
 
  handleChange(e)
  {
    const name =  e.target.name;
    const value = ((this.state.boolean_fields.includes(name)) ? (e.target.checked ): (e.target.value));
    var _billed_by_vendor = this.state.service.billed_by_vendor;
       this.setState(prevState => ({
        service:{
                    ...prevState.service,
                    [name]: value
                }
    }));

  }
  handleChangeServiceOption(e){
    const name = e.target.name;
    const value = ((this.state.boolean_fields.includes(name)) ? (e.target.checked ): (e.target.value));
    this.setState(prevState =>({
      service_option:{
        ...prevState.service_option,
        [name] : value
      }
    }));
  }
  onToastMessageChange(message)
  {
    this.setState({showToast: true, toastMessage:message});
  }
  onCloseToast(){
    this.setState({showToast:false, toastMessage:''});
  }
  
  createService(data, serviceOptionData){
    request = this.state.create_request;
    request.body = {service: data, service_option: serviceOptionData};
    fetchData = new FetchData(request);
    this.setState({isFetching:true});
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state and simulating the back click on success
         this.props.onToastMessageChange("Successfuly subscribed to service.") ;
         this.setState({isFetching: false});
          const back = this.childRef;
          back.current.click();
        
         
         } else {
          // handle error here
          let apiErrorMsg = response.body.exception instanceof Array ? convert_exception_array_to_string(Object.values(response.body.exception)) : response.body.exception.message;
          this.onToastMessageChange(apiErrorMsg) ;
          this.setState({isFetching: false});
         }
       })
       .catch(error => {
         console.log(error);
       });
       this.focus();

  }
  updateService(data, serviceOptionData){
    //console.log("In updateService and the service object passed to the controller is "+JSON.stringify(serviceOptionData));
    request = this.state.update_request;
    //request.url = "/uiapi/supplementary_services/".concat(this.props.id).concat("?company_id=").concat(this.props.company_id.toString().concat("&service_provider_id=").concat(this.props.service_provider_id));
    request.url = "/uiapi/supplementary_services/".concat(this.props.id).concat("?is_customer=").concat(this.props.is_customer).concat("&is_vendor=").concat(this.props.is_vendor).concat("&partner_id=").concat(this.props.partner_id);
    request.body= {service: data, service_option: serviceOptionData};
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
          this.props.onToastMessageChange("Successfuly updated service") ;
          this.setState({isFetching: false});
          const back = this.childRef;
          back.current.click();
          
         } else {
          // handle error here
          let apiErrorMsg = response.body.exception instanceof Array ? convert_exception_array_to_string(Object.values(response.body.exception)) : response.body.exception;
          this.onToastMessageChange(apiErrorMsg) ;
          
          this.setState({isFetching: false});
          
         }
       })
       .catch(error => {
         console.log(error);

       });
       this.focus();

  }



  handleSubmit(event){
     event.preventDefault();
     
     if(this.props.view == "edit")
     {
      this.updateService(this.state.service, this.state.service_option);
     }
     else
     {
      if(this.props.view == "subscribe")
      {
        this.createService(this.state.service, this.state.service_option);
      }
     }

    
  }
  formMount(resp, hadError)
  {
    if (!hadError)
    {
      let tds_percentage_list = [];
      tds_percentage_list.push({value: '', label: 'Select'});

      resp.form_request.response.tds_percentage_list.map((tds_percentage, index) =>
        tds_percentage_list.push({value: tds_percentage.company.id, label: tds_percentage.company.name}));

      this.setState({tds_percentage_list: tds_percentage_list});
    }
  }

 
  render()
  {
    return(
        <FetchAndRender requests = {this.state.requests}  onMount= {(resp,hadError) => this.formMount(resp, hadError)}>
              {({responses, requestHadError}) => (
                      <div>
              {(this.state.showToast) ? (<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>): null}
               <React.Fragment>
                {
                (this.props.view == "edit") ? (
                  <div>
                    <ServicesHeaderGroup  ref={this.childRef} heading="Edit Service" onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/>
                    <SXFormHorizontal horizontalValue="true" heading= {this.props.selectedService.name} onSubmit={(e) => this.handleSubmit(e)} >
                      <ServicesNameFormGroup  create = {false}  is_customer={this.props.is_customer} is_vendor={this.props.is_vendor} serviceOptionName={this.state.service_option.custom_name} serviceName={this.state.service.name}  service_option={this.state.service_option} service={this.state.service} service_category = {this.state.service_category} tdsPercentageList = {this.state.tds_percentage_list} onServiceOptionChange={(e)=>this.handleChangeServiceOption(e)} onChange = {(e) => this.handleChange(e)}/>
                    </SXFormHorizontal>
                  </div>

                ) : ((this.props.view == "subscribe")?
                (
                   <div>
                        <ServicesHeaderGroup ref={this.childRef}  heading="Subscribe Service" onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/>
                        <SXFormHorizontal horizontalValue = "true" heading= {this.props.selectedService.name} submitName="Subscribe" onSubmit = {(e) => this.handleSubmit(e)} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)} >
                        <ServicesNameFormGroup create={true} is_customer={this.props.is_customer} is_vendor={this.props.is_vendor} serviceName={this.props.selectedService.name}  serviceOptionName={this.state.service_option.custom_name} service_option={this.state.service_option} service = {this.state.service} service_category={this.state.service_category} tdsPercentageList = {this.state.tds_percentage_list} onServiceOptionChange={(e)=>this.handleChangeServiceOption(e)} onChange = {(e) => this.handleChange(e)} />
                        </SXFormHorizontal>
                    </div>
                  ): null
              )}
              </React.Fragment>
              </div>)
              }
  </FetchAndRender>
     );
   }
}



SupplementaryServicesForm.propTypes = {
  company_id: PropTypes.number.isRequired,
  service_id: PropTypes.number
}

const ServicesNameFormGroup = (props) => {

  let action = props.create? "create" : "edit";
   
  return (
    <div >
     <SXFieldGroup id="serviceOptionName" label="Name: " disabled= {props.service_option.is_disabled} name="custom_name" type="text"  defaultValue={props.serviceOptionName} onChange = {(e) => props.onServiceOptionChange(e)} />
      {(props.is_customer)? null :( <SXCheckBoxGroup id="isProvidedToCustomer" disabled= {props.service_option.is_disabled} label = "Provided To Customer: " name="provided_to_customer" checked={props.service.provided_to_customer} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_vendor )? null : (<SXCheckBoxGroup id="isProvidedByVendor" disabled= {props.service_option.is_disabled} label = "Provided By Vendor: " name="provided_by_vendor" checked={props.service.provided_by_vendor} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_customer)? null :(<SXCheckBoxGroup id="isBilledToCustomer" disabled= {props.service_option.is_disabled} label = "Billed To Customer: " name="billed_to_customer" checked={props.service.billed_to_customer} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_vendor)? null: (<SXCheckBoxGroup id="isBilledByVendor" disabled= {props.service_option.is_disabled} label = "Billed By Vendor: " name="billed_by_vendor" checked={props.service.billed_by_vendor} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_vendor)? null: (<SXCheckBoxGroup id="isCompleteOnCreate" disabled= {props.service_option.is_disabled } label = "Complete on Create: " name="complete_on_create" checked={props.service.complete_on_create} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_vendor || props.is_customer) ? null: (<SXCheckBoxGroup id="isInterBranch" disabled= {props.service_option.is_disabled} label = "Is Inter Branch: " name="is_inter_branch" checked={props.service.is_inter_branch} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_vendor || props.is_customer) ? null: (<SXCheckBoxGroup id="isCreditDebitNoteService" disabled= {props.service_option.is_disabled} label = "Is Credit/Debit Note Service: " name="is_credit_debit_note_service" checked={props.service.is_credit_debit_note_service} onChange={(e)=> props.onChange(e)}/>)}
      {(props.is_vendor || props.is_customer) ? null : ( ["label_for_ref_1", "label_for_ref_2", "label_for_ref_3", "label_for_ref_4", "label_for_ref_5"].map((label_for_ref) => 
         (<SXFieldGroup key={label_for_ref} id = {label_for_ref} label = {label_for_ref.split("_").map( (str) => str[0].toUpperCase() + str.substr(1, 100) ).join(" ") + ": "} type = "text" value={props.service[label_for_ref]} disabled= {props.service_option.is_disabled} name={label_for_ref} onChange={(e) => props.onChange(e)} /> )
      ))}

      {(props.is_vendor || props.is_customer || !["Generic Supplementary", "Vehicle Supplementary"].includes(props.service_category)) ? null : ( <SXCheckBoxGroup id="applicable_date_mandatory" name="applicable_date_mandatory" disabled= {props.service_option.is_disabled} label="Effective Dates Mandatory: " checked={props.service.applicable_date_mandatory} onChange={(e) => props.onChange(e)} /> )}
      {<SXSelectGroup id="default_tds_percentage_id" disabled= {props.service_option.is_disabled} label ="Default TDS %: " defaultVal = { action != "create" ? props.service.default_tds_percentage_id : props.tdsPercentageList[1].value} name="default_tds_percentage_id" type="select" items={props.tdsPercentageList} onChange={(e) => props.onChange(e)} />}
      {(props.is_customer || action == "create")? null : (<SXCheckBoxGroup id="is_disabled" label = "Disabled: " name="is_disabled" checked={props.service_option.is_disabled} onChange={(e)=> props.onServiceOptionChange(e)}/> )}
    </div>
      
  );
}

const ServicesHeaderGroup = React.forwardRef((props, ref) => {

  return(
 
      <div className="h5">
           {props.heading} &nbsp;
           <i className="fa fa-reply tipsy_tag" ref={ref} title="Back" onClick={(e) =>  props.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>
      </div>
      );
});








