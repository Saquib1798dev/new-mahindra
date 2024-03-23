<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:msxsl="urn:schemas-microsoft-com:xslt" xmlns:ext="http://exslt.org/common">
  <xsl:output method="html"/>

  <xsl:variable name="maxtrip">
    <xsl:for-each select="/invoice/transport-orders/transport-order/lrs/lr/*[starts-with(local-name(), 'postion')]">
      <xsl:sort select="." data-type="number" order="descending"/>
      <xsl:if test="position() = 1">
        <xsl:value-of select="."/>
      </xsl:if>
    </xsl:for-each>
  </xsl:variable>

  <xsl:variable name="maxlrs">
    <xsl:for-each select="/invoice/transport-orders/transport-order/*[starts-with(local-name(), 'postion')]">
      <xsl:sort select="." data-type="number" order="descending"/>
      <xsl:if test="position() = 1">
        <xsl:value-of select="."/>
      </xsl:if>
    </xsl:for-each>
  </xsl:variable>

  <xsl:variable name="max">
    <xsl:choose>
      <xsl:when test="$maxtrip != ''">
        <xsl:value-of select="$maxtrip"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$maxlrs"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <xsl:template match="/invoice">
    <xsl:apply-templates mode="first-page" select=".">
      <xsl:with-param name="invoicename" select='"Original for Recipient"'/>
    </xsl:apply-templates>
    <div class="clear"></div>
    <xsl:apply-templates mode="first-page" select=".">
      <xsl:with-param name="invoicename" select='"Duplicate for Supplier"'/>
    </xsl:apply-templates>
    <div class="clear"></div>

    <style>

      @media print{@page {size: landscape}}
      .first
      { width: 100%;
      height: 730px;
      padding: 70px 0px 0px 100px;
      <!--border: solid 1px #000;-->
      -webkit-transform: rotate(-90deg);
      -moz-transform:rotate(-90deg);
      filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }
    </style>
  </xsl:template>

  <!--"first-page"-->
  <xsl:template match="*" mode="first-page" >
    <xsl:param name="invoicename"/>
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="totalcharge" select="*/../total-charge"/>
    <div class="first">
      <table class="invisible_table" style="width:170%; ">
      <tr>
        <td style="width:20%; float: left;"><center><img src = "{logo}" width="200px" height="75px"></img></center></td>
        <td style="vertical-align: bottom; font-size: 20px;"></td>
        <td style="width:22%;">
          <span style="text-align: justify;-moz-text-align-last: center;text-align-last: center;">
            <xsl:value-of select="vendor-address-code"/><br />
            <xsl:value-of select="vendor-address-line1"/>&#160;
            <xsl:value-of select="vendor-address-line2"/>&#160;
            <xsl:value-of select="vendor-address-line3"/>&#160;
            <xsl:value-of select="vendor-city-name"/>&#160;
            <xsl:value-of select="vendor-pin"/><br />
            State: <u><xsl:value-of select="vendor-state"/></u>&#160;State Code: <u><xsl:value-of select="vendor-state-code"/></u> 
          </span>
        </td>
        <td style="vertical-align: middle; width:40%;"></td>
      </tr>
      <tr><td colspan="4"><hr style="border-top:"/></td></tr>
      <tr><td colspan="4" style="float: left;"><xsl:value-of select="$invoicename"/></td></tr>
      <tr>
        <td style="width:20%; float: left"></td>
        <td style="vertical-align: bottom; font-size: 20px;"><center><b>TAX INVOICE</b></center></td>
        <td style="width:22%;"></td>
        <td style="vertical-align: middle; width:40%;"></td>
      </tr>
    </table>
    <div class="primary" style="width: 100mm;">
      <table class="invisible_table">
        <!--<tr><td>To,</td></tr>-->
        <tr><td><u><xsl:value-of select="customer-name"/></u></td></tr>
        <tr><td><u><xsl:value-of select="customer-address-line1"/></u></td></tr>
        <tr><td><u><xsl:value-of select="customer-address-line2"/></u></td></tr>
        <tr><td><u><xsl:value-of select="customer-city-name"/></u> - <xsl:value-of select="customer-pin"/></td></tr>
        <tr><td>State: <xsl:value-of select="customer-state"/>  State Code: <xsl:value-of select="customer-state-code"/></td></tr>
      </table>
    </div>
    <!--<div class="clear"></div>-->
    <div class="primary" style="width: 70%">
        <table class="invisible_table">
          <tr><td><b>Customer PAN No :</b></td><td><xsl:value-of select='customer-tin'/></td></tr>
          <tr><td><b>Customer GSTIN :</b></td><td><xsl:value-of select='customer-gst-number'/></td></tr>
          <tr><td><b>Place of Supply (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
          <!--<tr><td><b>Address of Delivery (City, State) :</b></td><td><xsl:value-of select='vendor-city-name'/></td></tr>-->
          <tr><td><b>Address of Delivery (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
          <tr><td><b>GST payable under reverse charge :</b></td><td>No</td></tr>
        </table>
      </div>
      <div class="clear"></div>
    <table class="invisible_table">
      <tr><td colspan="3"></td></tr>
      <tr>
        <td><xsl:value-of select='additional-notes-1'/></td>
        <td><xsl:value-of select='additional-notes-2'/></td>
        <td><xsl:value-of select='additional-notes-3'/></td>
      </tr>
    </table>
    <div class="clear"></div>
    <hr style="border-top:"/>
    <div class="primary" style="width:75mm !important; font-size: 11px;">
        <table class="invisible_table">
          <tr>
            <td><b>Invoice # : </b></td>
            <xsl:choose>
              <xsl:when test="number != ''">
                <td><xsl:value-of select='number'/></td>
              </xsl:when>
              <xsl:otherwise>
                <td><xsl:value-of select='id'/></td>
              </xsl:otherwise>
            </xsl:choose>
          </tr>
          <tr><td><b>Invoice Date :</b></td><td><xsl:value-of select='invoice-date'/></td></tr>
          <tr><td><b>POD NO :</b></td><td></td></tr>
        </table>
      </div>
      <div class="secondary" style="width:94mm !important; font-size: 11px;">
        <table class="invisible_table">
          <tr><td><b>PAN No :</b></td><td><xsl:value-of select='tin'/></td></tr>
          <tr><td><b>GSTIN :</b></td><td><xsl:value-of select='vendor-gst-number'/></td></tr>
          <tr><td><b>CIN No :</b></td><td><xsl:value-of select='cst-number'/></td></tr>
          <tr><td><b>Nature of Services :</b></td><td><b><xsl:value-of select='contract-service-description'/></b></td></tr>
          <tr><td><b>HSN :</b></td><td><xsl:value-of select='contract-service-code'/> <!--- <xsl:value-of select='contract-service-description'/>--></td></tr>
        </table>
      </div>
      <div class="clear"></div>
            
      <table class="visible_table">
        <tr>
          <td><center>SR. No.</center></td>
          <td style="width:70%;"><center>Description</center></td>
          <td><center>Rate</center></td>
          <td><center>Total Amount</center></td>
        </tr>

        <xsl:variable name="invoice" select="/invoice"/>
        <xsl:variable name="sortedcopy">
          <xsl:for-each select="charges">
            <xsl:sort select="is-tax-line"/>
            <xsl:copy-of select="current()"/>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="sorted_to" select="ext:node-set($sortedcopy)" />
        
        <!--<xsl:for-each select="charges">-->
        <xsl:for-each select="$sorted_to/charges">
          <xsl:for-each select="*">
            <xsl:sort select="is-tax-line"/>
            <tr>
              <td><xsl:value-of select='position()'/></td>
              <td>
                <b>                  
                  <xsl:choose>
                    <xsl:when test= "type = 'igst_tax'">IGST (Integrated Tax)</xsl:when>
                    <xsl:when test= "type = 'cgst_tax'">CGST (Central Tax)</xsl:when>
                    <xsl:when test= "type = 'sgst_tax'">SGST (State Tax)</xsl:when>
                    <xsl:when test="is-tax-line = 'false'">                      
                      <xsl:choose>
                        <xsl:when test= "display-name = 'Freight charge'">Freight Charges as per Annexure</xsl:when>
                        <xsl:when test= "display-name != 'Freight charge'"><xsl:value-of select='display-name'/></xsl:when>
                      </xsl:choose>
                    </xsl:when>
                  </xsl:choose>
                </b>
              </td>
              <td style="text-align:right;">
                <xsl:if test="is-tax-line = 'true'">
                  <xsl:choose>
                    <!--<xsl:when test= "type = 'igst_tax'"><xsl:value-of select='../../igst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'cgst_tax'"><xsl:value-of select='../../cgst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'sgst_tax'"><xsl:value-of select='../../cgst-percentage'/>%</xsl:when>-->                    
                    <xsl:when test= "type = 'igst_tax'"><xsl:value-of select='$invoice/igst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'cgst_tax'"><xsl:value-of select='$invoice/cgst-percentage'/>%</xsl:when>
                    <xsl:when test= "type = 'sgst_tax'"><xsl:value-of select='$invoice/cgst-percentage'/>%</xsl:when>
                  </xsl:choose>
                </xsl:if>
              </td>
              <td style="text-align:right;"><xsl:value-of select='format-number(amount, "##,##0.00")'/></td>
            </tr>            
          </xsl:for-each>
        </xsl:for-each>
        <tr>
          <td></td>
          <td><b>Total</b></td>
          <td></td>
          <td style="text-align:right;"><strong><xsl:value-of select='format-number(*/../total-charge, "##,##0.00")'/></strong></td>
        </tr>
        <xsl:if test="../show-advance-paid = 'true'">
          <tr>
            <td></td>
            <td><strong>Advance Paid</strong></td>
            <td></td>
            <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-advance-paid, "##,##0.00")'/></strong></td>
          </tr>
          <tr>
            <td></td>
            <td><strong>Balance Payable</strong></td>
            <td></td>
            <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-balance-payable, "##,##0.00")'/></strong></td>
          </tr>
        </xsl:if>          
      </table>
      <br/>
      <div class="clear"></div>
      <p><b>Rupees : </b><u><xsl:value-of select='total-charge-in-words'/></u></p><br/>
      <p><b>Remark : Customer is not liabile to pay GST under Reverse Charge since Mahindra Logistics Limited being
      GTA supplier has opted to pay GST under Forward Charge.</b></p><br/><br/>
      <div class="clear"></div>
      <b>Terms and Conditions :</b><br/>
      <p style="font-size: 7.4pt;">
        1. All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
        2. No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
        3. Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
      </p><br/><!--<br/>-->
      For <b><xsl:value-of select="vendor-name"/>.</b><br/><br/><br/><br/><br/><!--<br/><br/>-->
      (Authorised Signatory)<br/><br/>
      <p style="font-size: 9pt;">
        <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/><br/>
        <b>Regd office address : </b>Mahindra Logistics Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
      </p>
      <div class="clear"></div>
    </div>
  </xsl:template>

  <xsl:variable name="invoiceid">
    <xsl:choose>
      <xsl:when test="invoice/number != ''">
        <xsl:value-of select='invoice/number'/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select='invoice/id'/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <xsl:variable name="invoicedate">
    <xsl:value-of select="invoice/invoice-date" />
  </xsl:variable>


</xsl:stylesheet>
