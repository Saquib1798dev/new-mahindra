class Locations extends React.Component {
  constructor(props) {
    super(props);
    console.log("LocationList: constructor");
    this.state = {
      requests: {location_request: {url: "/uiapi/locations?facility_id=".concat(this.props.facility_id.toString()) }},
      create_request:  {url: "/uiapi/locations?facility_id=".concat(this.props.facility_id.toString()), method:"POST" , body: null, id: "location_create_request"},
      delete_request: {url: null, method: "DELETE", body: null, id: "location_destroy_request"},
      update_request: {url: null, method:"PUT", body: null, id: "location_update_request"},
      locationTableVars: [{table_header: "Name", api_field:"name"}, 
                          {table_header: "Size Code", api_field: "size_code"},
                          {table_header: "Zone", api_field: "zone"},
                          {table_header: "Dock ?", api_field:"is_shipping_dock", bool: true},
                          {table_header: "Actions" }
                         ],
     view: "list",
     
     showAlert: true,
     selectedLocation: {},
     location_create_request: {url: "/uiapi/locations", method:"POST" , body: null, id: "location_create_request"}
    }
  }

  
  createLocation(data){
    console.log("In createLocation api")
    request = this.state.create_request;
    request.body = {location: data};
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
          this.props.onToastMessageChange("Successfully created location") ;
          this.setState({isFetching: false, view: "list"});
         } else {
          // handle error here
         }
       })
       .catch(error => {
         console.log(error);
       });

  }
  updateLocation(locationData){
    request = this.state.update_request;
    request.url = "/uiapi/locations/".concat(locationData.id).concat("?facility_id=").concat(this.props.facility_id.toString());
    request.body= {location: locationData};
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
          this.props.onToastMessageChange("Successfully updated location") ;
          this.setState({isFetching: false, view: "list"});
         } else {
          // handle error here
         }
       })
       .catch(error => {
         console.log(error);

       });
  }

  postLocation(locationData) {
    request = this.state.location_create_request;
    request.body = {location: locationData};
    fetchData = new FetchData(request);
    this.setState({isFetching: true})
    fetchData.execute()
      .then(response=> response.json)
  }

  deleteLocation(e){
    e.preventDefault();

    request = this.state.delete_request;
    request.url = "/uiapi/locations/".concat(this.state.selectedLocation.id).concat("?facility_id=").concat(this.props.facility_id.toString());
    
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
          this.props.onToastMessageChange("Successfully deleted location") ;   
          this.setState({isFetching: false, view: "list", showAlert: false});
          
         } else {
          // handle error here
          
         }
       })
       .catch(error => {
         console.log(error);
         
       });

  }

  onAddLocationButtonClick(e) {
    e.preventDefault();
    this.setState({view: "create"});
  }
  

  onActionButtonClick(loc, action){
    event.preventDefault();
   
    this.setState(
        {
          view: action,
          selectedLocation: loc,
          showAlert: true,
         
          
      }
    );
   

  }
  onAlertDismiss(e){
    this.setState({showAlert: false, view: "list"});
  }
  

  render() {
    
    return (
      <React.Fragment>
        {this.state.view == "list" ? (
          <FetchAndRender requests={this.state.requests} >
            {({responses, requestHadError}) => (
              <React.Fragment>
                {requestHadError ? (
                  <div> {responses.location_request.error.exception.message}</div> 
                ) : (

                  <div>
                   
                    <AddLocationButton onClick = {(e) => this.onAddLocationButtonClick(e)} />
                    <div>
                      <LocationTable tableVars = {this.state.locationTableVars} locations = {responses.location_request.response} onActionButtonClick ={(selectedLoc, action) =>this.onActionButtonClick(selectedLoc, action)}/> 
                    </div>

                  </div>
                )}
              </React.Fragment>

            )}
          </FetchAndRender>
        ) : null }
        {this.state.view == "create" ? ( <LocationForm facility_id={this.props.facility_id} view={this.state.view} onFormSubmit= {(data) => this.createLocation(data)} /> ) : null}
        {
          this.state.view == "delete"  ? (<SXModal message={'Are you sure you want to delete this location?'} showAlert={this.state.showAlert} title="Alert" handleDismiss={(e)=> this.onAlertDismiss(e)} onOkClick={(e)=> this.deleteLocation(e)}/>):  (null)
        }
        {
          this.state.view == "edit"? ( 
            <LocationForm id = {this.state.selectedLocation.id} selectedLocation= {this.state.selectedLocation} facility_id={this.props.facility_id} view={this.state.view}  onFormSubmit= {(data) => this.updateLocation(data)} /> ) : null
        }
      </React.Fragment> 
    );
  }
}
   
Locations.propTypes = {
  facility_id: PropTypes.number.isRequired,
  location_id: PropTypes.number
}

const AddLocationButton = (props) => {
  var Button = ReactBootstrap.Button;
  var Glyphicon = ReactBootstrap.Glyphicon;
  return (
    <div className="mt-2">
    <Button onClick={(e) => props.onClick(e)}>New Location</Button>
    </div>);
 
}
/*const AddActionButtons =(props )=>  {
  
  return (
    <div className="actions">
      <input title ="Edit" type="image" src="/assets/edit_small.png" onClick={(id) => props.onActionButtonClick(props.selectedLoc, "edit")}/>
     <input title ="Delete"  type="image" src="/assets/i/Icon-Delete.png" onClick={(id) =>  props.onActionButtonClick(props.selectedLoc, "delete")}/>
    </div>
    );
  
}*/

const LocationTable = (props) => {
  return (
    <React.Fragment>
      <SXTable hover>
        <LocationTableHeader tableVars = {props.tableVars} />
        <LocationTableRows tableVars = {props.tableVars} locations = {props.locations} onActionButtonClick={(selectedLoc, action)=>props.onActionButtonClick(selectedLoc, action)}/>
      </SXTable>
    </React.Fragment>
  );
}

const LocationTableHeader = (props) => {
  return (
    <thead>
      <tr>
        {props.tableVars.map((tableVar) => (<th key={tableVar.table_header} >{tableVar.table_header}</th>))}
      </tr>
    </thead>
  );
}

const LocationTableRows = (props) => {
  return <tbody>{props.locations.map(locationObj => (<LocationTableRow key={locationObj.location.id} location={locationObj.location} tableVars = {props.tableVars} id ={locationObj.location.id} onActionButtonClick={(selectedLoc, action)=>props.onActionButtonClick(selectedLoc, action)} />))}</tbody>;
}

const LocationTableRow = (props) => {
  return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          <td key={tableVar.table_header}>
            {
              tableVar.bool ? (
              props.location[tableVar.api_field] ? (<i className="fa fa-check tipsy_tag" style={{"color": "green"}}></i>):( null )
            ) : (tableVar.table_header == "Actions"? (<AddActionButtons showDeleteButton={true} deleteButtonTitle="Delete" deleteButtonAction="delete" showEditButton={true} selectedRow= {props.location} id ={props.id} onActionButtonClick={(selectedRow, action)=>props.onActionButtonClick(selectedRow, action)}/>):(props.location[tableVar.api_field])
            
            )
          }
          </td>
        )
      )}
    </tr>
  );
}





