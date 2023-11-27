class ZoneForm extends React.Component {
  constructor(props) {
    super(props);
    this.state = {
      zone: {
        zone: "",
        facility_id: this.props.facility_id,
      },
      requests: {}
    }
    if (this.props.id) {
      this.setState.requests.zone_request = {url: "/zones/".concat(this.props.id.toString()).concat("?facility_id").concat(this.props.facility_id.toString())};
    }
  }

  handleChange(e) {
    const name = e.target.name;
    const value = e.target.value;
    this.setState(previousState => ({
      zone: { ...previousState[name], [name]: value }
    }));
  }

  handleSubmit(e) {
    event.preventDefault();
    console.log("handleSubmit was executed");
    this.props.onFormSubmit(this.state.zone);
  }

  render()  {
    var Alert = ReactBootstrap.Alert;
    var Form = ReactBootstrap.Form;
    return (
        <FetchAndRender requests={this.state.requests} >
          {({responses, requestHadError}) => (
            <div>
              {requestHadError ? (
                <div>
                {Object.keys(responses).map(k => (
                  responses[k].error? (
                    <div key={k}>{JSON.stringify(responses[k].error)}</div>
                  ) : null
                ))}
                </div>
              ) : (
                <div>
                  <SXFormHorizontal heading= "Add Zone" onSubmit = {(e) => this.handleSubmit(e)} >
                    <ZoneNameFormGroup name = {responses.zone_request ? responses.zone_request.response.zone.zone : null} onChange = {(e) => this.handleChange(e)} />
                  </SXFormHorizontal>
                </div>
              )}
            </div>
          )}
        </FetchAndRender>
    );
  }
}

ZoneForm.propTypes = {
  facility_id: PropTypes.number.isRequired, 
  id: PropTypes.number
}

const ZoneNameFormGroup = (props) => {
  return (
    <SXFieldGroup id="zoneName" label="Name: " name="zone" type="text"  placeholder="Enter Zone Name" onChange = {(e) => props.onChange(e)} />
  );
}

