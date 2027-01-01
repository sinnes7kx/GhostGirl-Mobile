"""ROOT is this project, MODELS the folder with her models (GG_MODELS); neither models nor files made from them belong in the repository."""
import os
ROOT=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/../../..');MODELS=os.environ.get('GG_MODELS','.')
