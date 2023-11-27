class FetchData {

  constructor(request) {
    this.url = request.url;
    this.method = request.method;
    this.headers = request.headers;
    this.shouldPassRawData = request.shouldPassRawData;
    if (!this.shouldPassRawData && !this.headers) //the content type header to be set only for non file uploads
      this.headers = JSON.parse('{ "Content-Type": "application/json; charset=utf-8", "Accept": "application/json" }');
    this.body = request.body;
    this.default_method= 'GET';
    if (!this.method)
      this.method = 'GET';
    this.id = request.id;
    this.reloadWindowOn401 = request.reloadWindowOn401;
    if (this.reloadWindowOn401 == null)
      this.reloadWindowOn401 = true;
   
  }

  execute() {
    if (this.body && !(this.method in  ['GET', 'HEAD'] ) ) { // Hoping body will never be one of false 0 "" NaN. Change this if body is
      return fetch (this.url, {
          method: this.method,
          headers: this.headers,
          body: this.shouldPassRawData ? this.body : JSON.stringify(this.body)
        })
        .then(response => {
          if (response.status == 401 && this.reloadWindowOn401)  window.location.reload();
          if (this.id)  response.id = this.id;
          return response;
        });
    } else { 
      return fetch(this.url, {
          method: this.method,
          headers: this.headers
        })
        .then(response => {
          if (response.status == 401 && this.reloadWindowOn401)  window.location.reload();
          if (this.id) response.id = this.id;
          return response;
        });
    }
  }
 
}
 
