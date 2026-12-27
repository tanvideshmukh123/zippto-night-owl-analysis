import streamlit as st
import pandas as pd
from pathlib import Path
st.set_page_config(page_title='Zippto Night Owl',layout='wide')
st.title('Zippto Night Owl — Night vs Day economics')
df=pd.read_csv(Path(__file__).parent/'data'/'cleaned_delivered_orders_since_launch.csv',parse_dates=['created_ist'])
df['week']=((df.created_ist-df.created_ist.min()).dt.days//7)+1
cities=sorted(df.city_clean.dropna().unique())
city=st.sidebar.multiselect('City',cities,default=cities)
band=st.sidebar.multiselect('Hour band',['Night','Day'],default=['Night','Day'])
weeks=sorted(df.week.unique())
week=st.sidebar.multiselect('Week',weeks,default=weeks)
exp=st.sidebar.selectbox('Experiment group', ['All','free_delivery','control'])
x=df[df.city_clean.isin(city)&df.week.isin(week)].copy()
x['band']=x.is_night.map({True:'Night',False:'Day'})
x=x[x.band.isin(band)]
if exp!='All':
    # Assignment labels are available in experiment_assignment.csv
    a=pd.read_csv(Path(__file__).parent/'data'/'experiment_assignment.csv')
    x=x.merge(a[['customer_id','experiment_group']],on='customer_id',how='inner')
    x=x[x.experiment_group==exp]
c1,c2,c3,c4=st.columns(4)
c1.metric('Delivered orders',f'{len(x):,}')
c2.metric('GMV',f'₹{x.gmv.sum():,.0f}')
c3.metric('AOV',f'₹{x.gmv.mean():,.2f}')
c4.metric('Contribution / order',f'₹{x.contribution.mean():,.2f}')
st.subheader('Orders and contribution by hour band')
st.dataframe(x.groupby('is_night').agg(orders=('order_id','count'),gmv=('gmv','sum'),aov=('gmv','mean'),margin_per_order=('contribution','mean'),on_time_pct=('on_time','mean')).reset_index(),use_container_width=True)
st.subheader('Weekly demand')
st.line_chart(x.groupby(['week','is_night']).size().unstack(fill_value=0))
st.subheader('City economics')
st.bar_chart(x.groupby('city_clean').contribution.mean())
