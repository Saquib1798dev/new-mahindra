class LocationForm extends React.Component {
  constructor(props) {
    super(props);
    this.state = {
      requests: {
        zone_request: {url: "/uiapi/zones?facility_id=".concat(this.props.facility_id.toString()) },
        location_size_code_request: {url: "/uiapi/location_size_codes?facility_id=".concat(this.props.facility_id.toString()) },
        
      },

      location: {
                  name: '',
                  is_shipping_dock: false,
                  size_code: '',
                  zone: '',
                  
                }
   
    };
        
    if (this.props.id) {
      this.state.requests.req3 = {url: "/uiapi/locations/".concat(this.props.id.toString()).concat("?facility_id").concat(this.props.facility_id.toString())};
      this.state.location = this.props.selectedLocation;
    }

    
    this.handleSubmit = this.handleSubmit.bind(this);
    
  }

  handleChange(e)
  {
    const name = e.target.name;
    const value = ((name == "is_shipping_dock") ? (e.target.checked ): (e.target.value));
    
      this.setState(prevState => ({
      location:{
                  ...prevState.location,
                  [name]: value
                }
    }));
  }
  

  handleSubmit(event){
    event.preventDefault();
   this.props.onFormSubmit(this.state.location);
    
  }
   

  locationFormMount(resp, hadError) {
    
    if (!hadError) {
      this.setState(prevState => ({
        location:{
          ...prevState.location, 
          zone: this.props.view == "create" ? (resp.zone_request.response[0].zone.zone) : this.state.location.zone,
          size_code: this.props.view=="create"? (resp.location_size_code_request.response[0].location_size_code.name) : this.state.location.size_code

        }
      }));
    }
  }
  
  render()
  {
        return(
          <FetchAndRender requests={this.state.requests} onMount= {(resp,hadError) => this.locationFormMount(resp, hadError)}>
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

                  <SXFormHorizontal horizontalValue = "true" heading= "Add Location" onSubmit = {(e) => this.handleSubmit(e)} >
                    <LocationNameFormGroup create={true} zoneRequestResponse = {responses.zone_request ? responses.zone_request.response : null} sizeCodeRequestResponse={responses.location_size_code_request? responses.location_size_code_request.response : null}  is_shipping_dock={this.state.location.is_shipping_dock} onChange = {(e) => this.handleChange(e)} />

                  </SXFormHorizontal>
                </div>
              ): (this.props.view =="edit" ? ( 
                <div>
                  <SXFormHorizontal horizontalValue="true" heading="Edit Location" onSubmit={(e) => this.handleSubmit(e)}>
                  <LocationNameFormGroup  create = {false} locName={this.state.location.name} sizeCode= {this.state.location.size_code} zoneCode={this.state.location.zone} zoneRequestResponse = {responses.zone_request ? responses.zone_request.response : null} sizeCodeRequestResponse={responses.location_size_code_request? responses.location_size_code_request.response : null}  is_shipping_dock={this.state.location.is_shipping_dock} onChange = {(e) => this.handleChange(e)}/>
                  </SXFormHorizontal>
                  </div>) : null))
                
              
          }</div>)}
          </FetchAndRender>
          );
  }
}

const LocationNameFormGroup = (props) => {
  var sizeCodeList = [];
  var zoneList = [];
  let action = props.create? "create" : "edit";
  

    (props.sizeCodeRequestResponse).map((size, index) =>
        sizeCodeList.push({
          value: size.location_size_code.name,
          label: size.location_size_code.description
        })
        );

    (props.zoneRequestResponse).map((zone, index) =>
        zoneList.push({
          value: zone.zone.zone,
          label: zone.zone.zone
        })
        );
    
   var defaultSizeCode = (props.create)? sizeCodeList[0].value : props.sizeCode;
   var defaultZone = (props.create)? zoneList[0].value : props.zoneCode;  
   

  return (
    <div >
    {props.create ? (<SXFieldGroup id="locationName" label="Location: " name="name" type="text"  placeholder="Enter Location Name" onChange = {(e) => props.onChange(e)} />) : (<SXLabelGroup label="Location:" id="locationName" name="name" value={props.locName}/>)}
    <SXSelectGroup id="sizeCode" defaultVal={defaultSizeCode} label = "Size Code: " name="size_code" type="select" items={sizeCodeList} onChange ={(e)=> props.onChange(e)} />
    <SXSelectGroup id="zone" defaultVal = {defaultZone} label ="Zone: " name="zone" type="select" items={zoneList} onChange={(e) => props.onChange(e)} />
    <SXCheckBoxGroup id="isShippingDock" label = "Is Shipping Dock?: " name="is_shipping_dock" checked={props.is_shipping_dock} onChange={(e)=> props.onChange(e)}/>
    </div>
  );
}








