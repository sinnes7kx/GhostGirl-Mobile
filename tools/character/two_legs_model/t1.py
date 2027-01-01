from rig import *
import pickle
m=build();pickle.dump(m.__dict__,open('m.pkl','wb'))
