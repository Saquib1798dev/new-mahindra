class FetchAndRender extends React.Component {
// Don't use this class if there is refresh with setInterval.

  constructor(...args) {
    //console.log("FetchAndRender: constructor");
    super(...args);
    this.state = {
      response: null,
      error:  null,
      isFetching: null,
      responses: null,
      requestHadError: false
    }
  }

  componentDidUpdate(prevProps, prevState) {
    if (Object.keys(prevProps.requests).length !== Object.keys(this.props.requests).length)  {
      this.updateState();
    } else {
      for (requestId of Object.keys(this.props.requests)) {
        if (this.props.requests[requestId]['url'] !== prevProps.requests[requestId]['url'] ) {
          this.updateState();
          break;
        }
      }
    }
  }

  componentDidMount() {
   // console.log("FetchAndRender: componentDidMount");
  //  console.log(this.props.children);
    this.updateState();
  }

  updateState() {
    this.setState({isFetching: true});
    var responses = {};
    var promises = [];
    if (this.props.requests) {
      for (requestId of Object.keys(this.props.requests)) {
       // console.log("processing request " + requestId);
        let request = this.props.requests[requestId];
        request.id = requestId;
        request.reloadWindowOn401 = true;
        this.setState({isFetching: true});
        let fetchData = new FetchData(request);
        let fetchPromise = fetchData.execute()
          .then(response => {
            //console.log("In fetch and render execute..the response is ....");
            return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
          })
          .then(response => {
            if (response.ok) {
              //console.log("In fetch and render..the rsponse is ok");
              responses[response.id] = {response: response.body, error:null};
            } else {
             // console.log("In fetch and render..the rsponse is error");
              responses[response.id] = {response: {}, error: response.body};
              this.setState({requestHadError: true});
            }
          })
          .catch(error => {
            //console.log("In fetch and render..the rsponse is error");
            responses[error.id] = {response:null, error: "Unknown Error"}
            this.setState({requestHadError: true});
            console.log(error);
         });
         promises.push(fetchPromise);
      }
    }
    Promise.all(promises).then(values=> {
      //console.log("In promises.all().....");
      this.props.onMount && this.props.onMount(responses, this.state.requestHadError);
      this.setState({responses: responses, isFetching: false});
    });
  }

  render() {
    //console.log("FetchAndRender: render");
    // if autoHandleFetch is false, calling component will always be rendered.
    // If autoHandleFetch is true(default), calling component will be painted 
    // only after data or error is available from response.

    if (!this.props.autoHandleIsFetching || this.state.isFetching == false){
      //console.log("returning childeren in fetch and render");
      return this.props.children(this.state);
    }
    else { 
      var Spinner = ReactBootstrap.Spinner;
      return (
        <React.Fragment>
          <Spinner animation="grow" />
        </React.Fragment>
      )
    }
  }
}

FetchAndRender.propTypes = {
  
  // For multiple requests, pass requests object in following format 
  // { 
  //   req1: {url: "yoururl.com", method: "GET", headers: "", body: ""}
  //   req2: {url: "/relative/url/" method: "POST", header: "" body: ""}
  // }
  // Only url is mandatory. GET is default method. 
  // Output of this will be available in responses object in following format
  // {
  //   req1: {response: {actualApiOutput}, requestHadError: false}
  //   req2: {response: {}, error: {exception received from apis}, requestHadError: true}
  // }

  requests: PropTypes.object.isRequired,

  // if autoHandleFetch is false, calling component will always be rendered.
  // If autoHandleFetch is true(default), calling component will be painted 
  // only after data or error is available from response.

  autoHandleIsFetching: PropTypes.bool,
  onMount: PropTypes.func
}

FetchAndRender.defaultProps = {
  autoHandleIsFetching: true
}  
