<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/payment">
<html>
      <head>
          <style type="text/css">
              html, body
              {
                  font-size: 10.0pt;
                  color: #585B5C;
              }
              .table, td, th, a 
              {
                     font-size: 10.0pt;
              }
         </style>
      </head>
      <body>
<table>
<tr><td colspan='2' style="width:100%;">Hello,<br/><br/></td></tr>

<tr><td colspan='2' style="width:100%;">Receipt# <xsl:value-of select="shipx-payment-reference"/> for <xsl:value-of select="payment-entity-class"/> #<xsl:value-of select="payment-entity-number"/> has been canceled.<br/><br/></td></tr>

<tr><td colspan='2' style="width:100%;">Details of receipt are as below.<br/><br/></td></tr>

<tr><td style="text-align:left;width:10%;">Payment Type</td><td style="padding-left:5px;"> : <xsl:value-of select="payment-type"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Payor</td><td style="padding-left:5px;">         : <xsl:value-of select="payor-name"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Payee</td><td style="padding-left:5px;">         : <xsl:value-of select="payee-name"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Amount Paid</td><td style="padding-left:5px;">   : <xsl:value-of select="amount-paid"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">TDS</td><td style="padding-left:5px;">           : <xsl:value-of select="tds-amount"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Total Amount</td><td style="padding-left:5px;">  : <xsl:value-of select="amount"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Payment Date</td><td style="padding-left:5px;">  : <xsl:value-of select="payment-date"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Payment Mode</td><td style="padding-left:5px;">  : <xsl:value-of select="payment-mode"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Payment Detail</td><td style="padding-left:5px;">: <xsl:value-of select="payment-details"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Payment Status</td><td style="padding-left:5px;">: <xsl:value-of select="status"/><br/></td></tr>
<tr><td style="text-align:left;width:10%;">Notes</td><td style="padding-left:5px;">         : <xsl:value-of select="notes"/><br/></td></tr><br/>

<tr><br/><td colspan='2' style="width:100%;">For more details on the receipt, please check receipt online.<br/></td></tr>
<tr><td colspan='2' style="width:100%;">--<br/>
Powered by www.shipx.in<br/></td></tr>

</table>
</body>
</html>

</xsl:template>
</xsl:stylesheet>
