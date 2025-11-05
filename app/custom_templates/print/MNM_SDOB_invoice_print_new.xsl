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

    <xsl:variable name="customername" select="customer-name" />
    <!-- <p style="page-break-before: always;" /> -->
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
    <!--<xsl:variable name="totalcharge" select="sum(transport-orders/transport-order/total-charge)"/>-->
    <xsl:variable name="totalcharge" select="(*/../total-charge)"/>
    <xsl:variable name="chargableweightinkgs" select="sum(transport-orders/transport-order/chargable-weight-in-kgs)" />

    <div class="chapter">
      <xsl:apply-templates mode="second-page-heading" select="."/>
      <xsl:for-each select="transport-orders/transport-order">
        <xsl:apply-templates mode="second-page-details" select=".">
          <xsl:with-param name="pos" select="position()"/>
          <xsl:with-param name="consignor" select="$customername"/>
        </xsl:apply-templates>
        <xsl:if test= "position() = last()">
          <table class="visible_table" style="width:190%">
            <tr style="font-size:9px;">
              <!--<td colspan = "14" style="text-align:right; width: 400px;  word-break: break-all;">-->
              <td style="text-align:right; word-break: break-all;"><b>Total</b></td>
              <td style="text-align:right; width:60px;  word-break: break-all;">
                <b><xsl:value-of select='format-number($totalcharge, "##,##0.00")'/></b>
              </td>
            </tr>
          </table>
        </xsl:if>
        <xsl:if test= "position() = last()">
          <p style="text-align: right"></p>
        </xsl:if>
      </xsl:for-each>
    </div>
   <!--  <style>
      @media print{@page {size: landscape}}
      .first
        {
          width: 100%;
          height: 820px;
          padding: 80px 70px 70px 100px;
          -webkit-transform: rotate(-90deg);
          -moz-transform:rotate(-90deg);
          filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
        }
    </style> -->
    <br/>
    <table class="invisible_table">
      <tr>
        <xsl:for-each select="transport-orders/transport-order">
          <td>
            <xsl:choose>

              <!-- Case 1: Direct Lr -->
              <xsl:when test="@type='Lr' and string(pod-attachment) != ''">
                <img src="{pod-attachment}" width="800px" height="1200px"></img><br/><br/>
                <p style="font-size: 13pt;">
                  <b><xsl:value-of select="lr-number"/> : <xsl:value-of select="pod-file-name"/></b>
                </p>
              </xsl:when>

              <!-- Case 2: TripOrder with nested lrs/lr -->
              <xsl:when test="@type='TripOrder'">
                <xsl:for-each select="lrs/lr[string(pod-attachment) != '']">
                  <p style="page-break-before: always"/>
                  <img src = "{pod-attachment}" width="800px" height="1200px"></img><br/><br/>
                  <p style="font-size: 13pt ;">&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                                       &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                                      <b> <xsl:value-of select='lr-number'/> : <xsl:value-of select='pod-file-name'/></b></p>
                </xsl:for-each>

              </xsl:when>

            </xsl:choose>
          </td>
        </xsl:for-each>
      </tr>
    </table>
  </xsl:template>

  <!--"first-page"-->
  <xsl:template match="*" mode="first-page" >
    <xsl:param name="invoicename"/>
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="totalcharge" select="*/../total-charge"/>
    <xsl:variable name="chargableweightinkgs" select="sum(transport-orders/transport-order/chargable-weight-in-kgs)" />
    <div class="header">
      <div class="first">
        <table class="invisible_table" style="width:150%;">
          <tr>
            <td style="width:20%; float: left; margin-left: 80px;"><center><img src = "{logo}" width="200px" height="75px"></img></center></td>
            <td style="vertical-align: bottom; font-size: 20px; width:55%;"></td>
            <td style="width:35%;">
              <span style="text-align: justify;-moz-text-align-last: center; text-align-last: right;">
                <xsl:value-of select="vendor-address-line1"/><br />
                <xsl:value-of select="vendor-address-line2"/>&#160;
                <xsl:value-of select="vendor-address-line3"/>&#160;
                <xsl:value-of select="vendor-city-name"/>&#160;
                <xsl:value-of select="vendor-pin"/><br />
                State: <u><xsl:value-of select="vendor-state"/></u>&#160;&#160;&#160;&#160;&#160;&#160;State Code: <u><xsl:value-of select="vendor-state-code"/></u><br/>
                <xsl:value-of select="vendor-address-code"/>
              </span>
            </td>
            <td style="vertical-align: middle; width:40%;"></td>
          </tr>
          <tr><td colspan="4"><hr style="border-top:;width: 85%;"/></td></tr>
          <tr><td colspan="4" style="float: left;"><xsl:value-of select="$invoicename"/></td></tr>
          <tr>
            <td style="width:20%; float: left"></td>
            <td style="vertical-align: bottom; font-size: 20px;"><center><b>TAX INVOICE</b></center></td>
            <td style="width:22%;"></td>
            <td style="vertical-align: middle; width:40%;"></td>
          </tr>
        </table>
      </div>
      <div class="primary" style="width: 100mm;">
        <table class="invisible_table">
          <!--<tr><td>To,</td></tr>-->
          <tr><td><u><xsl:value-of select="customer-name"/></u></td></tr>
          <tr><td><u><xsl:value-of select="customer-address-line1"/></u></td></tr>
          <tr><td><u><xsl:value-of select="customer-address-line2"/></u></td></tr>
          <tr><td><u><xsl:value-of select="customer-city-name"/></u> - <xsl:value-of select="customer-pin"/></td></tr>
          <tr><td>State: <xsl:value-of select="customer-state"/>&#160;&#160;&#160;&#160;&#160;&#160;State Code: <xsl:value-of select="customer-state-code"/></td></tr>
        </table>
      </div>
      <div class="clear"></div>
      <div class="primary" style="width: 90%">
        <table class="invisible_table">
          <tr><td><b>Customer PAN No :</b></td><td><xsl:value-of select='customer-tin'/></td></tr>
          <tr><td><b>Customer GSTIN :</b></td><td><xsl:value-of select='customer-gst-number'/></td></tr>
          <tr><td><b>Place of Supply (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
          <tr><td><b>Address of Delivery (City, State) :</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
    <tr><td><b>GST payable under reverse charge :</b></td><td>No</td></tr>
      <!--<td><xsl:value-of select='gst-payable-under-reverse-charge'/></td></tr>-->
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
    <hr style="border-top:;width: 85%;"/>
    <div class="primary" style="width:75mm !important; font-size: 11px;">
      <table class="invisible_table">
        <!-- <tr>Dupli -->
        <tr>
          <td><b>Invoice # :</b></td>
          <xsl:choose>
            <xsl:when test="number != ''">
              <td><xsl:value-of select='number'/></td>
            </xsl:when>
            <xsl:otherwise>
              <td><xsl:value-of select='id'/></td>
            </xsl:otherwise>
          </xsl:choose>
        </tr>
        <tr>
          <td><b>Invoice Date :</b></td>
          <td><xsl:value-of select='invoice-date'/></td>
        </tr>
      </table>
    </div>
      <div class="secondary" style="width:94mm !important; font-size: 11px;">
        <table class="invisible_table">
          <tr><td><b>PAN No :</b></td><td><xsl:value-of select='tin'/></td></tr>
          <tr><td><b>GSTIN :</b></td><td><xsl:value-of select='vendor-gst-number'/></td></tr>
          <tr><td><b>CIN No :</b></td><td><xsl:value-of select='cst-number'/></td></tr>
          <tr><td><b>Nature of Services :</b></td><td><b>Transportation of Goods by Road</b></td></tr>
          <tr><td><b>HSN/ SAC :</b></td><td><xsl:value-of select='contract-service-code'/> <!--- <xsl:value-of select='contract-service-description'/>--></td></tr>
        </table>
      </div>
      <div class="clear"></div>
      <table class="visible_table" style="width: 90%;">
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
      <b class="total-charges">Rupees : </b><u class="total-charges"><xsl:value-of select='total-charge-in-words'/></u><br/>
        <b class="remarks">Remarks : </b><p class="remarks">MLL being a GTA exempted from issue of e-Invoice</p><br/>
        <b style="text-align:right; font-size: 7.4pt;"> Declaration :</b>
        <p class="declaration">"I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to transport of goods supplied by us during the financial year <xsl:value-of select='invoice-date-fin-year'/> under forward charge
        </p>
        <p class="declaration">‘I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more  than the aggregate turnover notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule’
        </p><br/>
        <b class="total-charges">Terms and Conditions :</b><br/>
        <p class ="terms-condition-content">
          1. All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
          2. No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
          3. Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.<br/>
          4. This being a GTA service, the relevant Goods and Services Tax is to be paid by the recipient of service directly into the Government Treasury.<br/>
          5. We declare, input tax credit on inputs, capital goods and input services, used for supply of transportation of Goods by Road, has not been taken under the provisions of the Goods and Services Tax.
        </p>

          <style>
            /* CSS styles */
            .declaration-content {
              font-size: 9.4pt;
            }

            .declaration{
              font-size: 9.4pt;
            }

            .head-offc-address{
              font-size: 9pt;
            }

            .terms-condition-content{
              font-size: 7.4pt;
              width: 92%;
            }

            .total-charges{
              font-size: 7.4pt;
            }

            .remarks{
              font-size: 7.4pt;
              display: inline;
              margin: 0;
              padding: 0;

            }

            @page landscape{
              size: a4 landscape;
            }

            @media print {

              .header {
                <!-- padding: 30px; -->
              }

              .chapter{
                page: landscape;
                width: 80%;
                height: 820px;
                padding: 80px 70px 70px 100px;
              }  
            }

          </style>
          <p class="declaration-content">
            <br/>
            <br/>
            <p class="declaration">For <b>MAHINDRA LOGISTICS LIMITED.</b><br/><br/><br/>
            (Authorised Signatory)<br/><br/></p>
            <p class="head-offc-address">
              <b>Head Office address : </b>Mahindra Logistics Ltd., 10th Floor, Arena Space, Plot No.20, JVLR Road, Near Majas Bus Depot, Jogeshwari (East), Mumbai - 400060<br/>
              <b>Regd office address : </b>Mahindra Logistics Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
            </p>
          </p>
          <xsl:if test="not(sdob-print = 'print')">
            <p style="page-break-after: always"/>
          </xsl:if>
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

 <xsl:template match="*" mode="second-page-heading" >
    <xsl:variable name="unit-type" select="sum(transport-orders/transport-order/product-details/product-detail/unit-type)"/>
    <table class="invisible_table" style="width:191%;">
      <tr>
        <td style="vertical-align: top;width:100%;">
          <center>
            <b>ANNEXURE</b>
          </center>
        </td>
      </tr>
    </table>
    <table class="invisible_table" style="width:181%;">
      <tr>
        <td style="width:120px;"><b>Invoice # : </b><xsl:value-of select='$invoiceid'/></td>
        <!--<xsl:choose>
        <xsl:when test="number != ''">
          <td><xsl:value-of select='number'/></td>
        </xsl:when>
        <xsl:otherwise>
          <td><xsl:value-of select='id'/></td>
        </xsl:otherwise>
      </xsl:choose>-->
        <td style="width:60%;"></td>
        <td style="width:200px;"><b>Invoice Date : </b><xsl:value-of select='$invoicedate'/></td>
      </tr>
    </table>
    <br/>
    <table class="visible_table" style="width:190%;">
      <tr style="font-size:9px;">
        <td style="width:20px;  word-break: break-all;"><b>SR. No.</b></td>
        <td style="width:60px;  word-break: break-all;"><b>From</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Station/ Depot</b></td>
        <td style="width:60px;  word-break: break-all;"><b>State</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Type Of Customer's</b></td>
        <td style="width:80px;  word-break: break-all;"><b>Model</b></td>
        <td style="width:80px;  word-break: break-all;"><b>Vehicle No</b></td>
        <td style="width:80px;  word-break: break-all;"><b>LR and GR. NO.</b></td>
        <td style="width:65px;  word-break: break-all;"><b>LR and GR DATE</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Invoice No.</b></td>
        <td style="width:60px;  word-break: break-all;"><b>Chassis No.</b></td>
        <td style="width:15px;  word-break: break-all;"><b>qty</b></td>
        <td style="width:40px;  word-break: break-all;"><b>Destination KM</b></td>
        <td style="width:50px;  word-break: break-all;"><b>Vehicle Category</b></td>
        <td style="width:60px; word-break: break-all;"><b>RATE PER K.M</b></td>
        <td style="width:60px;  word-break: break-all;"><b>T.Amount. </b></td>
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="second-page-details" >
     <xsl:variable name="lr-units" select="translate(number(product-details/product-detail/lr-units), 'aN', '0')"/>
    <xsl:variable name="lr-vehicle-number" select="product-details/product-detail/lr-vehicle-number"/>
    <xsl:variable name="product-count" select="product-details/product-detail/product-count"/>
    <xsl:variable name="lr-type-of-customer" select="product-details/product-detail/lr-type-of-customer"/>
    <xsl:variable name="destination-km" select="product-details/product-detail/destination-km"/>
    <xsl:variable name="lr-truck-type" select="product-details/product-detail/lr-truck-type"/>
    <xsl:variable name="lr-truck-max-weight" select="product-details/product-detail/lr-truck-max-weight"/>
    <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
    <xsl:variable name="loading-charge" select="translate(number(charges/loading-charge), 'aN', '0')"/>
    <xsl:variable name="rate-per-km" select="translate(number(product-details/product-detail/rate-per-km), 'aN', '0')"/>
    <xsl:variable name="totalcharge" select="translate(number(total-charge), 'aN', '0')"/>
    <!--<xsl:variable name="total-weight" select="sum(lrs/lr/weight-in-tonnes)"/>-->
    <xsl:variable name="total-weight" select="sum(lrs/lr/weight-in-kgs)"/>

    <table class="visible_table" style="width:190%;">
      <xsl:for-each select="product-details/product-detail">
        <tr style="font-size:9px;">
        <td style="width:20px;  word-break: break-all;"><xsl:value-of select='position()'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='lr-consignor-city'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='lr-consignee-city'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select="lr-consignee-state"/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='$lr-type-of-customer'/></td>
        <td style="width:80px;  word-break: break-all;"><xsl:value-of select='product-name'/></td>
        <td style="width:80px;  word-break: break-all;"><xsl:value-of select='$lr-vehicle-number'/></td>
        <td style="width:80px;  word-break: break-all;"><xsl:value-of select='lr-number'/></td>
        <td style="width:65px;  word-break: break-all;"><xsl:value-of select='lr-dispatch-date'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='lr-invoice-number'/></td>
        <td style="width:60px;  word-break: break-all;"><xsl:value-of select='inventory-reference'/></td>
        <td style="width:15px;  word-break: break-all;"><xsl:value-of select='lr-units'/></td>
        <td style="width:40px;  word-break: break-all;"><xsl:value-of select='$destination-km'/></td>
        <td style="width:50px;  word-break: break-all;"><xsl:value-of select='$lr-truck-type'/></td>
        <xsl:choose>
          <xsl:when test="$lr-truck-max-weight = 0.0">
            <td style="width:60px; word-break: break-all; text-align: center;">
              <xsl:value-of select="$rate-per-km"/>
            </td>
          </xsl:when>
          <xsl:otherwise>
            <td style="width:60px; word-break: break-all; text-align: center;">
              <xsl:value-of select="format-number($rate-per-km div $lr-truck-max-weight, '0.00')"/>
            </td>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:if test="position() = 1">
          <td style="width:60px; word-break: break-all; text-align: center;" rowspan="{ $product-count }">
            <xsl:value-of select='$freight-charge'/>
          </td>
        </xsl:if>
        </tr>
      </xsl:for-each>
    </table>
  </xsl:template>
</xsl:stylesheet>