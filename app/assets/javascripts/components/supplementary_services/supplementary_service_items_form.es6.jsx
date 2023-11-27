class SupplementaryServiceItemForm extends React.Component {

  constructor(props) {
    super(props);
    this.state = {
     requests: {unit_request: {url: "/uiapi/supplementary_service_items/get_service_item_units?company_id=".concat(this.props.company_id.toString()) },
             
      },
      create_request:  {url: null, method:"POST" , body: null, id: "service__item_create_request"},
      update_request: {url: null, method:"PUT", body: null, id: "service_item_update_request"}, 

      serviceItem: {
                  name: '',
                  unit_type: '',
                  company_id: this.props.company_id,
                  provided_service_id: this.props.provided_service_id,
                  display_name: '',
                  description:'',
                  active: true
                       
                },
                showToast:false,
                toastMessage:''
   
    };
    this.focus = this.focus.bind(this);
        
    if (this.props.id) {
      
      this.state.serviceItem = this.props.selectedServiceItem;
    }
        
    this.handleSubmit = this.handleSubmit.bind(this);
    this.childRef = React.createRef();
    
  }

  focus(){
    window.scrollTo(0, 0);
  }
 

  handleToastMessage(messageValue){
    
    this.setState({showToast:true, toastMessage:messageValue});
   
   }
   onCloseToast(e){
   
      this.setState({showToast:false, toastMessage:''});
    }

  handleChange(e)
  {
    const name = e.target.name;
    const value = ((name == "active") ? (e.target.checked ): (e.target.value));
    
      this.setState(prevState => ({
      serviceItem:{
                  ...prevState.serviceItem,
                  [name]: value
                }
    }));
  }
  
    createServiceItem(data){
    request = this.state.create_request;
    request.url =  "/uiapi/supplementary_service_items?provided_service_id=".concat(this.props.provided_service_id.toString());
    request.body = {service_item: data};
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
          this.props.handleToastMessage("Successfuly created service item") ;
          
          this.setState({isFetching: false});
          const back = this.childRef;
          back.current.click();
         } else {
          // handle error here
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));        
          this.handleToastMessage(apiErrorMsg);
          this.setState({isFetching: false});
         }
       })
       .catch(error => {
         console.log(error);
       });
       this.focus();
    }

    updateServiceItem(data){
    //console.log("In updateService and the service object passed to the controller is "+JSON.stringify(serviceOptionData));
    request = this.state.update_request;
    request.url = "/uiapi/supplementary_service_items/".concat(this.props.id).concat("?provided_service_id=").concat(this.state.serviceItem.provided_service_id);
    request.body= {service_item: data};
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
       
        this.props.handleToastMessage("Successfuly updated service item") ;
          this.setState({isFetching: false});
          const back = this.childRef;
          back.current.click();
         } else {
          // handle error here
          
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));      
          this.handleToastMessage(apiErrorMsg) ;
          this.setState({isFetching: false});
         }
       })
       .catch(error => {
         console.log(error) ;;

       });
       this.focus();

  }

  handleSubmit(event){
    event.preventDefault();
    if(this.props.view =="edit")
    {
        this.updateServiceItem(this.state.serviceItem);
    }
    else{
      if(this.props.view=="create")
      {
        this.createServiceItem(this.state.serviceItem);
      }
    }
    
    
  }
  serviceItemFormMount(resp, hadError) {
       
    if (!hadError) {
      this.setState(prevState => ({
        serviceItem:{
          ...prevState.serviceItem, 
          unit_type: this.props.view == "create" ? (resp.unit_request.response[0]) : (this.props.selectedServiceItem.unit_type ) //? this.state.serviceItem.unit_type : resp.unit_request.response[0]),

        }
      }));
    }
  }
 
  render()
  {
   
    return(
          <div>
          {this.state.showToast? (<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>):null}
          <FetchAndRender requests={this.state.requests} onMount= {(resp,hadError) => this.serviceItemFormMount(resp, hadError)}>
          {
            ({responses, requestHadError}) => (
            <div>
            {requestHadError ? (
               <div>
                {
                  Object.keys(responses).map(k => (
                  responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                 ))
                }
               </div>
              ) :
              
              (
                this.props.view =="create" ? (
                
                 <div>
                 <ServiceItemHeaderGroup ref={this.childRef} heading="Create Service Item" provided_service_name={this.props.provided_service_name} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/>
                  <SXFormHorizontal horizontalValue = "true"  onSubmit = {(e) => this.handleSubmit(e)} >
                  <SupplementaryServiceItemFormGroup create={true} unitRequestResponse = {responses.unit_request.response} onChange = {(e) => this.handleChange(e)} />

                  </SXFormHorizontal>
                </div>
              ): (this.props.view =="edit" ? ( 
                <div>
                  <ServiceItemHeaderGroup ref={this.childRef}
                   heading="Edit Service Item" provided_service_name={this.props.provided_service_name}
                   onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/>
                  <SXFormHorizontal horizontalValue="true"  onSubmit={(e) => this.handleSubmit(e)}>
                  <SupplementaryServiceItemFormGroup   create = {false} serviceItem={this.state.serviceItem} serviceItemName={this.state.serviceItem.name} unit={this.state.serviceItem.unit_type} unitRequestResponse = {responses.unit_request.response} onChange = {(e) => this.handleChange(e)}/>
                  </SXFormHorizontal>
                  </div>) : null))
                
              
          }</div>)}
          </FetchAndRender>
          </div>
          );
  }
}

const SupplementaryServiceItemFormGroup = (props) => {
   var unitList = [];
  let action = props.create? "create" : "edit";
  
  (props.unitRequestResponse).map((unit, index) =>
        unitList.push({
          value: unit,
          label: unit
        })
        );
  
   var defaultUnit = (props.create)? unitList[0].value : props.unit;  

   var displayNamePlaceHolder = (props.create)? "Enter Service Item Name" : (props.serviceItem.display_name);
   var descriptionPlaceHolder = (props.create)? "Enter Service Item Notes" : (props.serviceItem.description);
   

  return (
    <div >
    {props.create ? (<SXFieldGroup id="serviceItemName" label="Code: " name="name" type="text"  placeholder="Enter Service Item Code" onChange = {(e) => props.onChange(e)} />) : (<SXLabelGroup label="Code:" id="serviceItemName" name="name" value={props.serviceItemName}/>)}
    {props.create? (<SXFieldGroup id="serviceItemDisplayName" label="Name: " name="display_name" type="text"  placeholder={displayNamePlaceHolder} onChange = {(e) => props.onChange(e)} /> ) : (<SXFieldGroup id="serviceItemDisplayName" label="Name: " name="display_name" type="text"  defaultValue={displayNamePlaceHolder} placeholder={displayNamePlaceHolder} onChange = {(e) => props.onChange(e)} />)}
    {props.create? (<SXFieldGroup id="serviceItemDescription" label="Notes: " name="description" type="text"  placeholder={descriptionPlaceHolder} onChange = {(e) => props.onChange(e)} />) :(<SXFieldGroup id="serviceItemDescription" label="Notes: " name="description" type="text"  defaultValue={descriptionPlaceHolder} placeholder={descriptionPlaceHolder} onChange = {(e) => props.onChange(e)} />)}
    <SXSelectGroup className="custom_select" id="unit" defaultVal = {defaultUnit} label ="Unit Type: " name="unit_type" type="select" items={unitList} onChange={(e) => props.onChange(e)} />
    {props.create? null : (<SXCheckBoxGroup id="active" label = "Enabled: " name="active" checked={props.serviceItem.active} onChange={(e)=> props.onChange(e)}/>)}
    </div>
  );
}

const ServiceItemHeaderGroup = React.forwardRef((props, ref) =>{
  var Row = ReactBootstrap.Row;
  var heading = props.heading.concat(" for ").concat(props.provided_service_name);
  return (
      <div className="h4">
           {heading} &nbsp;
           <i className="fa fa-reply tipsy_tag" title="Back" ref={ref} onClick={(e) =>  props.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>
      </div>
  

  );
});
SupplementaryServiceItemForm.propTypes = {
  company_id: PropTypes.number.isRequired,
  service_item_id: PropTypes.number
}








