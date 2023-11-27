class WmsConfig extends React.Component {
  constructor(props) {
    super(props);
    this.state = {
      requests: {facility_req : { url: "/uiapi/facilities/".concat(this.props.facility_id.toString()) } },
      tab: "locations",
      view: "list",
      navs: [{title: "Locations", eventKey: "locations"},
             {title: "Zones", eventKey: "zones"},
             {title: "Putaway Preference", eventKey: "putaway_preference"},
             {title: "Size Codes", eventKey: "size_codes",  disabled: true},
             {title: "DropDown Testing", eventKey: "dropdowns", type: "dropdown",
              dropdowns: [ { title: "dropdown1", eventKey: "dropdown1"} ,
                          {title:"dropdown2", eventKey: "dropdown2"} ]
               } ],
      showToast:false,
      toastMessage: ' '


    }
  }

  onTabButtonClick(e) {
    e.preventDefault();
    this.setState({tab: e.target.id});
  }

  navHandleSelect(eventKey, event) {
    this.setState({tab: eventKey});
  }

  handleToastMessage(messageValue){
    console.log("I am in handleToastMessage of index and the messageValue is "+messageValue);
    this.setState({showToast:true, toastMessage:messageValue});
   
    
  }
  onCloseToast(e){
   
    this.setState({showToast:false, toastMessage:''});
  }

  render(){
    console.log("In render of index");
    console.log("The value of show Toast is " + this.state.showToast+" and toastMessage is " + this.state.toastMessage);
    return (
      <AuthProvider>
        <IfAuthorized privileges="manage_warehouse" displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
          <FetchAndRender requests={this.state.requests} >
            {({responses, requestHadError}) => (
              <React.Fragment>
                {requestHadError ? ( 
                  <div> {responses.facility_req.error.exception.message} </div>
                ) : (
                  <div>
                    <FacilityInfo facility={responses.facility_req.response.facility} />
                    
                    <SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>
                    
                    <SXNavs navs= {this.state.navs} activeNav = {this.state.navs[0].eventKey} navHandleSelect = {(k) => this.navHandleSelect(k)} />
                    {this.state.tab == "locations" ? <Locations onToastMessageChange={(messageValue)=>this.handleToastMessage(messageValue)} facility_id={this.props.facility_id} /> : null}
                    {this.state.tab == "zones" ? <Zones facility_id={this.props.facility_id}/> : null}
                    {this.state.tab == "putaway_preference" ? <PutawayPreference /> : null}
    
                  </div>
                )}
              </React.Fragment>
            )}
          </FetchAndRender>
        </IfAuthorized> 
      </AuthProvider>
    );
  }
}

const FacilityInfo = (props) => {
  return (
    <div> <strong> Warehouse Configurations for {props.facility.name}, {props.facility.city}, {props.facility.state}</strong> </div>
  );
}

const PutawayPreference = (props) => {
  return <h3>Putaway Preferences in Making </h3>;
}

