<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/invoices">
<p>
Hello,<br/><br/>

Please find attached Bulk Invoices.<br/>

<xsl:choose>
   <xsl:when test="/invoices/invoice">
			Please download the POD copies from the following links <br/>
		  <table class="visible_table">
		    <tr>
		      <td style="width: 15%"><strong>Invoice Number</strong></td>
		      <td style="width: 85%"><strong>POD Zip link</strong></td>
		    </tr>
		    <xsl:for-each select="/invoices/invoice">
		    	<xsl:if test="send-pod-url = 'true'">
			      <tr style="height: 20px;">
			          <td><xsl:value-of select='number'/></td>
			          <td>
			            <xsl:variable name="hyperlink"><xsl:value-of select="pod-url" /></xsl:variable>
		    					<a href="{$hyperlink}"> <xsl:value-of select="pod-url" /></a>
			          </td>
			      </tr>
			    </xsl:if>  
		    </xsl:for-each>
		  </table>
	  </xsl:when>
   <xsl:otherwise>
   	<br/>
   </xsl:otherwise>
</xsl:choose>
 
  
<br/><br/>

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

